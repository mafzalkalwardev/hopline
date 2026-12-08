import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import 'package:hopline/crypto/hopline_crypto.dart';
import 'package:hopline/crypto/identity.dart';
import 'package:hopline/domain/chat_message.dart';
import 'package:hopline/domain/envelope.dart';
import 'package:hopline/domain/peer.dart';
import 'package:hopline/permissions/mesh_permissions.dart';
import 'package:hopline/protocol/ids.dart';
import 'package:hopline/protocol/limits.dart';
import 'package:hopline/routing/mesh_router.dart';
import 'package:hopline/storage/message_store.dart';
import 'package:hopline/transport/mesh_transport.dart';

typedef TransportBuilder = MeshTransport Function(
  String deviceId,
  String displayName,
);

class MeshController extends ChangeNotifier {
  MeshController({
    required this._store,
    required this._transportBuilder,
    MeshPermissions? permissions,
    HoplineCrypto? crypto,
    String Function()? ids,
    this.autoWrap = true,
  }) : _permissions = permissions ?? const AndroidMeshPermissions(),
       _crypto = crypto ?? HoplineCrypto(),
       _ids = ids ?? newId;

  final MessageStore _store;
  final TransportBuilder _transportBuilder;
  final MeshPermissions _permissions;
  final HoplineCrypto _crypto;
  final String Function() _ids;
  final List<Future<void>> _work = [];
  Future<void> _tail = Future<void>.value();

  bool autoWrap;
  bool ready = false;
  LocalIdentity? identity;
  List<ChatMessage> messages = [];
  List<PeerRecord> peers = [];
  String radioMessage = 'Starting Hopline.';
  String? fingerprint;

  MeshRouter? _router;
  MeshTransport? _transport;
  final Map<String, Uint8List> _broadcastKeys = {};
  bool _disposed = false;

  bool get needsOnboarding => identity == null;

  Future<void> bootstrap() async {
    identity = await _store.loadIdentity();
    messages = await _store.loadMessages();
    peers = await _store.loadPeers();
    _broadcastKeys.addAll(await _store.loadBroadcastKeys());
    if (identity != null) {
      fingerprint = await publicKeyFingerprint(identity!.publicKey);
      await _bringUp();
    }
    ready = true;
    _notify();
  }

  Future<String?> onboard(String rawName) async {
    final error = validateDisplayName(rawName);
    if (error != null) {
      return error;
    }
    identity = await LocalIdentity.generate(rawName.trim());
    await _store.saveIdentity(identity!);
    fingerprint = await publicKeyFingerprint(identity!.publicKey);
    await _bringUp();
    _notify();
    return null;
  }

  Future<String?> rename(String rawName) async {
    final current = identity;
    if (current == null) {
      return 'Pick a display name first.';
    }
    final error = validateDisplayName(rawName);
    if (error != null) {
      return error;
    }
    identity = current.renamed(rawName.trim());
    await _store.saveIdentity(identity!);
    _announce();
    _notify();
    return null;
  }

  Future<void> setThemeMode(String mode) async {
    final current = identity;
    if (current == null) {
      return;
    }
    identity = current.withTheme(mode);
    await _store.saveIdentity(identity!);
    _notify();
  }

  Future<String?> sendText(String chatId, String rawText) async {
    final me = identity;
    final router = _router;
    if (me == null || router == null) {
      return 'Finish setup before sending.';
    }
    final error = validateChatText(rawText);
    if (error != null) {
      return error;
    }
    final text = rawText.trim();
    final id = _ids();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (chatId == ProtocolLimits.broadcastChat) {
      final sealed = await _crypto.sealBroadcast(
        broadcastKey: me.broadcastSecret,
        messageId: id,
        originId: me.deviceId,
        plaintext: utf8.encode(text),
      );
      final envelope = _sealedEnvelope(
        id: id,
        destinationId: null,
        kind: MessageKind.broadcast,
        sealed: sealed,
        sender: me,
      );
      await _rememberOutgoing(
        id: id,
        chatId: chatId,
        text: text,
        now: now,
        status: 'sent',
        kind: MessageKind.broadcast,
        envelope: envelope,
      );
      router.originate(envelope);
      _notify();
      return null;
    }
    if (!chatId.startsWith('dm:')) {
      return 'Unknown chat.';
    }
    final peerId = chatId.substring(3);
    final peer = _peer(peerId);
    final key = peer?.publicKey;
    if (key == null) {
      return 'That phone has not announced a key yet.';
    }
    final sealed = await _crypto.sealUnicast(
      sender: await me.keyPair(),
      recipient: SimplePublicKey(key, type: KeyPairType.x25519),
      messageId: id,
      kind: 'dm',
      originId: me.deviceId,
      destinationId: peerId,
      plaintext: utf8.encode(text),
    );
    final envelope = _sealedEnvelope(
      id: id,
      destinationId: peerId,
      kind: MessageKind.dm,
      sealed: sealed,
      sender: me,
    );
    await _rememberOutgoing(
      id: id,
      chatId: chatId,
      text: text,
      now: now,
      status: 'pending',
      kind: MessageKind.dm,
      envelope: envelope,
    );
    router.originate(envelope, awaitAck: true);
    _notify();
    return null;
  }

  Future<void> shareKeys() async {
    for (final peer in peers) {
      final key = peer.publicKey;
      if (key == null || peer.deviceId == identity?.deviceId) {
        continue;
      }
      await _sendKeywrap(peer.deviceId, key);
    }
  }

  Future<void> settle() async {
    while (_work.isNotEmpty) {
      final batch = List<Future<void>>.of(_work);
      _work.clear();
      await Future.wait(batch);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_transport?.stop());
    super.dispose();
  }

  Future<void> _bringUp() async {
    final me = identity;
    if (me == null) {
      return;
    }
    final transport = _transportBuilder(me.deviceId, me.displayName);
    _transport = transport;
    final seen = await _store.loadSeen();
    final router = MeshRouter(
      localId: me.deviceId,
      transport: transport,
      seen: seen,
      onDeliver: _onDeliver,
      onSeen: (id) {
        unawaited(_store.addSeen(id));
      },
      onOutboxAdded: (envelope) {
        unawaited(_store.saveOutbox(envelope.id, envelope.toJsonString()));
      },
      onOutboxRemoved: (id) {
        unawaited(_store.removeOutbox(id));
      },
      onRelayAdded: (envelope) {
        unawaited(_store.saveRelay(envelope.id, envelope.toJsonString()));
      },
      onRelayRemoved: (id) {
        unawaited(_store.removeRelay(id));
      },
      onNeighbor: (deviceId, online) {
        _noteDirect(deviceId, online);
        if (online) {
          _announce();
        }
      },
      onAckRefresh: (envelope) {
        final task = _lock(() => _sendAuthenticatedAck(envelope));
        _work.add(task);
        unawaited(
          task.whenComplete(() {
            _work.remove(task);
          }),
        );
      },
    );
    final outbox = await _store.loadOutbox();
    router.restoreOutbox(outbox.values.map(Envelope.fromJsonString));
    final relay = await _store.loadRelay();
    router.restoreRelay(relay.values.map(Envelope.fromJsonString));
    router.start();
    _router = router;
    final outcome = await _permissions.request();
    radioMessage = outcome.message;
    if (!outcome.granted) {
      return;
    }
    try {
      await transport.start();
    } on MeshSendException catch (error) {
      radioMessage = error.message;
    }
    _announce();
  }

  void _announce() {
    final me = identity;
    final router = _router;
    if (me == null || router == null) {
      return;
    }
    final payload = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'displayName': me.displayName,
          'publicKey': base64Encode(me.publicKey),
        }),
      ),
    );
    router.originate(
      Envelope(
        id: _ids(),
        originId: me.deviceId,
        destinationId: null,
        ttl: ProtocolLimits.defaultTtl,
        hops: 0,
        path: [me.deviceId],
        kind: MessageKind.announce,
        payload: payload,
      ),
    );
  }

  void _onDeliver(Envelope envelope) {
    final task = _lock(() => _handle(envelope));
    _work.add(task);
    unawaited(
      task.whenComplete(() {
        _work.remove(task);
      }),
    );
  }

  Future<void> _lock(Future<void> Function() action) {
    final run = _tail.then((_) => action());
    _tail = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _handle(Envelope envelope) async {
    switch (envelope.kind) {
      case MessageKind.announce:
        await _onAnnounce(envelope);
      case MessageKind.ack:
        await _onAck(envelope);
      case MessageKind.dm:
        await _onDm(envelope);
      case MessageKind.broadcast:
        await _onBroadcast(envelope);
      case MessageKind.keywrap:
        await _onKeywrap(envelope);
    }
    _notify();
  }

  Future<void> _onAnnounce(Envelope envelope) async {
    final decoded = jsonDecode(utf8.decode(envelope.payload));
    if (decoded is! Map) {
      return;
    }
    final name = decoded['displayName'];
    final rawKey = decoded['publicKey'];
    if (name is! String || rawKey is! String) {
      return;
    }
    final key = Uint8List.fromList(base64Decode(rawKey));
    final existing = _peer(envelope.originId);
    if (existing != null &&
        existing.publicKey != null &&
        !_same(existing.publicKey!, key)) {
      return;
    }
    final record = PeerRecord(
      deviceId: envelope.originId,
      displayName: name,
      publicKey: existing?.publicKey ?? key,
      hops: envelope.hops,
      path: envelope.path,
      direct: existing?.direct ?? false,
      lastSeenMillis: DateTime.now().millisecondsSinceEpoch,
    );
    await _putPeer(record);
    if (autoWrap && record.publicKey != null) {
      await _sendKeywrap(record.deviceId, record.publicKey!);
    }
  }

  Future<void> _onAck(Envelope envelope) async {
    final me = identity;
    final claimed = envelope.ackFor;
    final senderKey = envelope.senderPublicKey;
    if (me == null ||
        claimed == null ||
        senderKey == null ||
        envelope.nonce == null ||
        envelope.mac == null ||
        envelope.ephemeralPublicKey == null) {
      return;
    }
    final current = _message(claimed);
    if (current == null || current.direction != 'out') {
      return;
    }
    if (!current.chatId.startsWith('dm:')) {
      return;
    }
    final peerId = current.chatId.substring(3);
    if (envelope.originId != peerId || envelope.destinationId != me.deviceId) {
      return;
    }
    final known = _peer(peerId)?.publicKey;
    if (known != null && !_same(known, senderKey)) {
      return;
    }
    try {
      final clear = await _crypto.openUnicast(
        recipient: await me.keyPair(),
        sender: SimplePublicKey(senderKey, type: KeyPairType.x25519),
        messageId: envelope.id,
        kind: 'ack',
        originId: envelope.originId,
        destinationId: envelope.destinationId,
        sealed: SealedPayload(
          ephemeralPublicKey: envelope.ephemeralPublicKey,
          nonce: envelope.nonce!,
          cipherText: envelope.payload,
          mac: envelope.mac!,
        ),
      );
      if (utf8.decode(clear) != claimed) {
        return;
      }
      final updated = current.copy(status: 'delivered');
      await _store.updateMessage(updated);
      _replaceMessage(updated);
      _router?.acceptAck(claimed);
    } on SecretBoxAuthenticationError {
      return;
    }
  }

  Future<void> _onDm(Envelope envelope) async {
    final me = identity;
    final senderKey = envelope.senderPublicKey;
    if (me == null || senderKey == null || envelope.nonce == null || envelope.mac == null) {
      return;
    }
    if (envelope.destinationId != me.deviceId) {
      return;
    }
    final existing = _message(envelope.id);
    if (existing != null && existing.status == 'received') {
      _router?.noteAccepted(envelope.id);
      await _sendAuthenticatedAck(envelope);
      return;
    }
    final known = _peer(envelope.originId)?.publicKey;
    if (known != null && !_same(known, senderKey)) {
      return;
    }
    try {
      final clear = await _crypto.openUnicast(
        recipient: await me.keyPair(),
        sender: SimplePublicKey(senderKey, type: KeyPairType.x25519),
        messageId: envelope.id,
        kind: 'dm',
        originId: envelope.originId,
        destinationId: envelope.destinationId,
        sealed: SealedPayload(
          ephemeralPublicKey: envelope.ephemeralPublicKey,
          nonce: envelope.nonce!,
          cipherText: envelope.payload,
          mac: envelope.mac!,
        ),
      );
      if (known == null) {
        await _putPeer(
          PeerRecord(
            deviceId: envelope.originId,
            displayName: _peer(envelope.originId)?.displayName ?? 'Nearby phone',
            publicKey: senderKey,
            hops: envelope.hops,
            path: envelope.path,
            direct: _peer(envelope.originId)?.direct ?? false,
            lastSeenMillis: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
      await _saveIncoming(
        envelope: envelope,
        chatId: ProtocolLimits.dmChat(envelope.originId),
        text: utf8.decode(clear),
        status: 'received',
      );
      _router?.noteAccepted(envelope.id);
      await _sendAuthenticatedAck(envelope);
    } on SecretBoxAuthenticationError {
      await _saveIncoming(
        envelope: envelope,
        chatId: ProtocolLimits.dmChat(envelope.originId),
        text: 'Cannot read this message.',
        status: 'undecryptable',
      );
    }
  }

  Future<void> _sendAuthenticatedAck(Envelope original) async {
    final me = identity;
    final router = _router;
    final senderKey = original.senderPublicKey;
    if (me == null || router == null || senderKey == null) {
      return;
    }
    final id = _ids();
    final sealed = await _crypto.sealUnicast(
      sender: await me.keyPair(),
      recipient: SimplePublicKey(senderKey, type: KeyPairType.x25519),
      messageId: id,
      kind: 'ack',
      originId: me.deviceId,
      destinationId: original.originId,
      plaintext: utf8.encode(original.id),
    );
    router.originate(
      _sealedEnvelope(
        id: id,
        destinationId: original.originId,
        kind: MessageKind.ack,
        sealed: sealed,
        sender: me,
        ackFor: original.id,
      ),
    );
  }

  Future<void> _onBroadcast(Envelope envelope) async {
    final me = identity;
    if (me == null) {
      return;
    }
    final ownerKey = envelope.originId == me.deviceId
        ? me.broadcastKey
        : _broadcastKeys[envelope.originId];
    if (ownerKey == null || envelope.nonce == null || envelope.mac == null) {
      await _saveIncoming(
        envelope: envelope,
        chatId: ProtocolLimits.broadcastChat,
        text: 'Waiting for the channel key.',
        status: 'undecryptable',
        sealed: true,
      );
      return;
    }
    try {
      final clear = await _crypto.openBroadcast(
        broadcastKey: SecretKey(ownerKey),
        messageId: envelope.id,
        originId: envelope.originId,
        sealed: SealedPayload(
          nonce: envelope.nonce!,
          cipherText: envelope.payload,
          mac: envelope.mac!,
        ),
      );
      await _saveIncoming(
        envelope: envelope,
        chatId: ProtocolLimits.broadcastChat,
        text: utf8.decode(clear),
        status: 'received',
      );
    } on SecretBoxAuthenticationError {
      await _saveIncoming(
        envelope: envelope,
        chatId: ProtocolLimits.broadcastChat,
        text: 'Cannot read this message.',
        status: 'undecryptable',
        sealed: true,
      );
    }
  }

  Future<void> _onKeywrap(Envelope envelope) async {
    final me = identity;
    final senderKey = envelope.senderPublicKey;
    if (me == null ||
        senderKey == null ||
        envelope.nonce == null ||
        envelope.mac == null ||
        envelope.destinationId != me.deviceId) {
      return;
    }
    final known = _peer(envelope.originId)?.publicKey;
    if (known != null && !_same(known, senderKey)) {
      return;
    }
    try {
      final clear = await _crypto.openUnicast(
        recipient: await me.keyPair(),
        sender: SimplePublicKey(senderKey, type: KeyPairType.x25519),
        messageId: envelope.id,
        kind: 'keywrap',
        originId: envelope.originId,
        destinationId: envelope.destinationId,
        sealed: SealedPayload(
          ephemeralPublicKey: envelope.ephemeralPublicKey,
          nonce: envelope.nonce!,
          cipherText: envelope.payload,
          mac: envelope.mac!,
        ),
      );
      final key = Uint8List.fromList(clear);
      _broadcastKeys[envelope.originId] = key;
      await _store.saveBroadcastKey(envelope.originId, key);
      await _retryHeld();
    } on SecretBoxAuthenticationError {
      return;
    }
  }

  Future<void> _retryHeld() async {
    final held = messages
        .where((message) => message.status == 'undecryptable' && message.sealedJson != null)
        .toList();
    for (final message in held) {
      await _onBroadcast(Envelope.fromJsonString(message.sealedJson!));
    }
  }

  Future<void> _sendKeywrap(String peerId, Uint8List publicKey) async {
    final me = identity;
    final router = _router;
    if (me == null || router == null || peerId == me.deviceId) {
      return;
    }
    final id = _ids();
    final sealed = await _crypto.sealUnicast(
      sender: await me.keyPair(),
      recipient: SimplePublicKey(publicKey, type: KeyPairType.x25519),
      messageId: id,
      kind: 'keywrap',
      originId: me.deviceId,
      destinationId: peerId,
      plaintext: me.broadcastKey,
    );
    router.originate(
      _sealedEnvelope(
        id: id,
        destinationId: peerId,
        kind: MessageKind.keywrap,
        sealed: sealed,
        sender: me,
      ),
    );
  }

  Future<void> _rememberOutgoing({
    required String id,
    required String chatId,
    required String text,
    required int now,
    required String status,
    required MessageKind kind,
    required Envelope envelope,
  }) async {
    final message = ChatMessage(
      id: id,
      chatId: chatId,
      originId: identity!.deviceId,
      text: text,
      createdAtMillis: now,
      status: status,
      direction: 'out',
      hopCount: 0,
      path: envelope.path,
      kind: kind.name,
    );
    await _store.saveMessage(message);
    messages = [...messages, message];
  }

  Future<void> _saveIncoming({
    required Envelope envelope,
    required String chatId,
    required String text,
    required String status,
    bool sealed = false,
  }) async {
    final message = ChatMessage(
      id: envelope.id,
      chatId: chatId,
      originId: envelope.originId,
      text: text,
      createdAtMillis: DateTime.now().millisecondsSinceEpoch,
      status: status,
      direction: 'in',
      hopCount: envelope.hops,
      path: envelope.path,
      kind: envelope.kind.name,
      sealedJson: sealed ? envelope.toJsonString() : null,
    );
    await _store.updateMessage(message);
    _replaceMessage(message);
  }

  void _noteDirect(String deviceId, bool online) {
    if (deviceId == identity?.deviceId) {
      return;
    }
    final task = _lock(() async {
      final existing = _peer(deviceId);
      final record = PeerRecord(
        deviceId: deviceId,
        displayName: existing?.displayName ?? 'Nearby phone',
        publicKey: existing?.publicKey,
        hops: existing == null || existing.hops == 0 ? 1 : existing.hops,
        path: existing?.path ?? [identity?.deviceId ?? '', deviceId],
        direct: online,
        lastSeenMillis: DateTime.now().millisecondsSinceEpoch,
      );
      await _putPeer(record);
      _notify();
    });
    _work.add(task);
    unawaited(
      task.whenComplete(() {
        _work.remove(task);
      }),
    );
  }

  Future<void> _putPeer(PeerRecord record) async {
    await _store.savePeer(record);
    final next = [...peers.where((peer) => peer.deviceId != record.deviceId), record];
    next.sort((a, b) => a.displayName.compareTo(b.displayName));
    peers = next;
  }

  PeerRecord? _peer(String deviceId) {
    for (final peer in peers) {
      if (peer.deviceId == deviceId) {
        return peer;
      }
    }
    return null;
  }

  ChatMessage? _message(String id) {
    for (final message in messages) {
      if (message.id == id) {
        return message;
      }
    }
    return null;
  }

  void _replaceMessage(ChatMessage message) {
    final index = messages.indexWhere((item) => item.id == message.id);
    if (index < 0) {
      messages = [...messages, message];
      return;
    }
    final next = [...messages];
    next[index] = message;
    messages = next;
  }

  Envelope _sealedEnvelope({
    required String id,
    required String? destinationId,
    required MessageKind kind,
    required SealedPayload sealed,
    required LocalIdentity sender,
    String? ackFor,
  }) {
    return Envelope(
      id: id,
      originId: sender.deviceId,
      destinationId: destinationId,
      ttl: ProtocolLimits.defaultTtl,
      hops: 0,
      path: [sender.deviceId],
      kind: kind,
      payload: sealed.cipherText,
      ackFor: ackFor,
      senderPublicKey: kind == MessageKind.broadcast ? null : sender.publicKey,
      ephemeralPublicKey: sealed.ephemeralPublicKey,
      nonce: sealed.nonce,
      mac: sealed.mac,
    );
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}
