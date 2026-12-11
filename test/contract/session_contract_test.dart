import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:hopline/domain/envelope.dart';
import 'package:hopline/domain/peer.dart';
import 'package:hopline/permissions/mesh_permissions.dart';
import 'package:hopline/protocol/limits.dart';
import 'package:hopline/routing/mesh_router.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/storage/memory_message_store.dart';
import 'package:hopline/transport/sim_network.dart';

void main() {
  test('two phones exchange a direct message and a broadcast', () async {
    final network = SimNetwork();
    final ada = await _phone(network, 'Ada');
    final bea = await _phone(network, 'Bea');
    network.link(ada.identity!.deviceId, bea.identity!.deviceId);
    await _quiet([ada, bea]);

    expect(ada.peers.single.link.name, 'direct');
    expect(bea.peers.single.displayName, 'Ada');

    final dm = ProtocolLimits.dmChat(bea.identity!.deviceId);
    expect(await ada.sendText(dm, 'on my way'), isNull);
    await _quiet([ada, bea]);
    expect(bea.messages.single.text, 'on my way');
    expect(ada.messages.single.status, 'delivered');

    expect(
      await ada.sendText(ProtocolLimits.broadcastChat, 'lab door'),
      isNull,
    );
    await _quiet([ada, bea]);
    expect(
      bea.messages.where((message) => message.text == 'lab door'),
      hasLength(1),
    );
  });

  test('a relay cannot read a unicast and can read a broadcast', () async {
    final network = SimNetwork();
    final ada = await _phone(network, 'Ada');
    final ray = await _phone(network, 'Ray');
    final bea = await _phone(network, 'Bea');
    network.link(ada.identity!.deviceId, ray.identity!.deviceId);
    network.link(ray.identity!.deviceId, bea.identity!.deviceId);
    await _quiet([ada, ray, bea]);

    final far = ada.peers.singleWhere(
      (peer) => peer.deviceId == bea.identity!.deviceId,
    );
    expect(far.link.name, 'relayed');
    expect(far.hops, greaterThan(1));

    expect(
      await ada.sendText(
        ProtocolLimits.dmChat(bea.identity!.deviceId),
        'secret',
      ),
      isNull,
    );
    await _quiet([ada, ray, bea]);
    expect(bea.messages.single.text, 'secret');
    expect(bea.messages.single.hopCount, 2);
    expect(ray.messages.where((message) => message.text == 'secret'), isEmpty);
    expect(ada.messages.single.status, 'delivered');

    expect(await ada.sendText(ProtocolLimits.broadcastChat, 'crowd'), isNull);
    await _quiet([ada, ray, bea]);
    expect(ray.messages.single.text, 'crowd');
    expect(
      bea.messages.where((message) => message.text == 'crowd'),
      hasLength(1),
    );
  });

  test('a broadcast waits for the channel key, then opens', () async {
    final network = SimNetwork();
    final ada = await _phone(network, 'Ada', autoWrap: false);
    final bea = await _phone(network, 'Bea');
    network.link(ada.identity!.deviceId, bea.identity!.deviceId);
    await _quiet([ada, bea]);

    expect(
      await ada.sendText(ProtocolLimits.broadcastChat, 'hold this'),
      isNull,
    );
    await _quiet([ada, bea]);
    expect(bea.messages.single.status, 'undecryptable');

    await ada.shareKeys();
    await _quiet([ada, bea]);
    expect(bea.messages.single.text, 'hold this');
    expect(bea.messages.single.status, 'received');
  });

  test('an offline unicast is delivered when the peer returns', () async {
    final network = SimNetwork();
    final ada = await _phone(network, 'Ada');
    final bea = await _phone(network, 'Bea');
    final adaId = ada.identity!.deviceId;
    final beaId = bea.identity!.deviceId;
    network.link(adaId, beaId);
    await _quiet([ada, bea]);
    network.unlink(adaId, beaId);
    await _quiet([ada, bea]);
    expect(ada.peers.single.link, PeerLink.lost);

    expect(await ada.sendText(ProtocolLimits.dmChat(beaId), 'queued'), isNull);
    expect(ada.messages.single.status, 'pending');
    expect(bea.messages, isEmpty);

    network.link(adaId, beaId);
    await _quiet([ada, bea]);
    expect(bea.messages.single.text, 'queued');
    expect(ada.messages.single.status, 'delivered');
  });

  test(
    'a picture is delivered over a relay and stays unreadable there',
    () async {
      final network = SimNetwork();
      final ada = await _phone(network, 'Ada');
      final ray = await _phone(network, 'Ray');
      final bea = await _phone(network, 'Bea');
      final adaId = ada.identity!.deviceId;
      final rayId = ray.identity!.deviceId;
      final beaId = bea.identity!.deviceId;
      network.link(adaId, rayId);
      network.link(rayId, beaId);
      await _quiet([ada, ray, bea]);
      final jpeg = Uint8List.fromList(
        img.encodeJpg(img.Image(width: 16, height: 12)),
      );
      expect(await ada.sendImage(ProtocolLimits.dmChat(beaId), jpeg), isNull);
      await _quiet([ada, ray, bea]);
      final received = bea.messages.where((message) => message.kind == 'image');
      expect(received, hasLength(1));
      expect(received.single.imageBytes, isNotNull);
      expect(received.single.status, 'received');
      expect(ada.messages.single.status, 'delivered');
      expect(ray.messages.where((message) => message.kind == 'image'), isEmpty);
    },
  );

  test('a forged cleartext ack does not mark the message delivered', () async {
    final network = SimNetwork();
    final ada = await _phone(network, 'Ada');
    final bea = await _phone(network, 'Bea');
    final adaId = ada.identity!.deviceId;
    final beaId = bea.identity!.deviceId;
    final rogue = MeshRouter(
      localId: 'rogue',
      transport: network.open('rogue'),
      onDeliver: (_) {},
    );
    rogue.start();
    network.link(adaId, beaId);
    await _quiet([ada, bea]);
    network.unlink(adaId, beaId);
    await _quiet([ada, bea]);

    expect(await ada.sendText(ProtocolLimits.dmChat(beaId), 'secret'), isNull);
    final id = ada.messages.single.id;
    expect(ada.messages.single.status, 'pending');

    network.link('rogue', adaId);
    rogue.originate(
      Envelope(
        id: 'forged-ack',
        originId: beaId,
        destinationId: adaId,
        ttl: 4,
        hops: 0,
        path: const ['rogue'],
        kind: MessageKind.ack,
        payload: Uint8List(0),
        ackFor: id,
      ),
    );
    await _quiet([ada, bea]);
    expect(ada.messages.single.status, 'pending');
    expect(bea.messages, isEmpty);
  });

  test(
    'a damaged ciphertext is not acknowledged and a retry still delivers',
    () async {
      final network = SimNetwork();
      network.rewriteOnce = (bytes) {
        final envelope = Envelope.decode(bytes);
        if (envelope.kind != MessageKind.dm || envelope.payload.isEmpty) {
          return null;
        }
        final flipped = Uint8List.fromList(envelope.payload);
        flipped[0] ^= 0xff;
        return envelope.copyWith(payload: flipped).encode();
      };
      final ada = await _phone(network, 'Ada');
      final bea = await _phone(network, 'Bea');
      final adaId = ada.identity!.deviceId;
      final beaId = bea.identity!.deviceId;
      network.link(adaId, beaId);
      await _quiet([ada, bea]);

      expect(
        await ada.sendText(ProtocolLimits.dmChat(beaId), 'intact'),
        isNull,
      );
      await _quiet([ada, bea]);
      expect(ada.messages.single.status, 'pending');
      expect(bea.messages.single.status, 'undecryptable');

      network.unlink(adaId, beaId);
      network.link(adaId, beaId);
      await _quiet([ada, bea]);
      expect(bea.messages.single.text, 'intact');
      expect(bea.messages.single.status, 'received');
      expect(ada.messages.single.status, 'delivered');
    },
  );

  test('both phones share a safety number, and a rotated broadcast key still delivers', () async {
    final network = SimNetwork();
    final ada = await _phone(network, 'Ada');
    final bea = await _phone(network, 'Bea');
    network.link(ada.identity!.deviceId, bea.identity!.deviceId);
    await _quiet([ada, bea]);

    final adaNumber = await ada.safetyNumberFor(bea.identity!.deviceId);
    final beaNumber = await bea.safetyNumberFor(ada.identity!.deviceId);
    expect(adaNumber, isNotNull);
    expect(adaNumber, beaNumber);

    expect(await ada.sendText(ProtocolLimits.broadcastChat, 'before'), isNull);
    await _quiet([ada, bea]);
    expect(await ada.rotateBroadcastKey(), isNull);
    await _quiet([ada, bea]);
    expect(await ada.sendText(ProtocolLimits.broadcastChat, 'after'), isNull);
    await _quiet([ada, bea]);
    expect(bea.messages.map((message) => message.text), contains('before'));
    expect(bea.messages.map((message) => message.text), contains('after'));
  });
}

Future<MeshController> _phone(
  SimNetwork network,
  String name, {
  bool autoWrap = true,
}) async {
  final controller = MeshController(
    store: MemoryMessageStore(),
    transportBuilder: (id, displayName) => network.open(id),
    permissions: const AllowPermissions(),
    autoWrap: autoWrap,
  );
  await controller.bootstrap();
  expect(await controller.onboard(name), isNull);
  return controller;
}

Future<void> _quiet(List<MeshController> nodes) async {
  for (var round = 0; round < 12; round++) {
    for (final node in nodes) {
      await node.settle();
    }
  }
}
