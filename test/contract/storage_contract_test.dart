import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hopline/crypto/identity.dart';
import 'package:hopline/domain/chat_message.dart';
import 'package:hopline/domain/peer.dart';
import 'package:hopline/storage/sqlite_message_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('identity, chats, outbox, and seen ids survive a new store', () async {
    final dir = Directory.systemTemp.createTempSync('hopline-store');
    final path = '${dir.path}/hopline.db';
    final first = await SqliteMessageStore.openFile(path);
    final identity = await LocalIdentity.generate('Ada');
    await first.saveIdentity(identity.withTheme('dark'));
    await first.savePeer(
      PeerRecord(
        deviceId: 'peer-1',
        displayName: 'Bea',
        publicKey: Uint8List.fromList([1, 2, 3, 4]),
        hops: 2,
        path: const ['ada', 'mid', 'peer-1'],
        direct: false,
        lastSeenMillis: 10,
      ),
    );
    await first.saveMessage(
      const ChatMessage(
        id: 'm1',
        chatId: 'dm:peer-1',
        originId: 'ada',
        text: 'stored',
        createdAtMillis: 11,
        status: 'pending',
        direction: 'out',
        hopCount: 0,
        path: ['ada'],
        kind: 'dm',
      ),
    );
    await first.saveOutbox('m1', '{"id":"m1"}');
    await first.saveRelay('r1', '{"id":"r1"}');
    await first.addSeen('m1');
    await first.saveBroadcastKey('peer-1', Uint8List.fromList([9, 9]));
    await first.close();

    final second = await SqliteMessageStore.openFile(path);
    final loaded = await second.loadIdentity();
    expect(loaded?.displayName, 'Ada');
    expect(loaded?.themeMode, 'dark');
    expect(loaded?.publicKey, identity.publicKey);
    expect(loaded?.privateKey, identity.privateKey);
    final peers = await second.loadPeers();
    expect(peers.single.displayName, 'Bea');
    expect(peers.single.hops, 2);
    expect(peers.single.publicKey, [1, 2, 3, 4]);
    final messages = await second.loadMessages();
    expect(messages.single.text, 'stored');
    expect(messages.single.status, 'pending');
    expect(await second.loadOutbox(), {'m1': '{"id":"m1"}'});
    expect(await second.loadRelay(), {'r1': '{"id":"r1"}'});
    expect(await second.loadSeen(), {'m1'});
    expect((await second.loadBroadcastKeys())['peer-1'], [9, 9]);
    await second.close();
    dir.deleteSync(recursive: true);
  });
}
