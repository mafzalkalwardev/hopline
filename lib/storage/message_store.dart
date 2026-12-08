import 'dart:typed_data';

import 'package:hopline/crypto/identity.dart';
import 'package:hopline/domain/chat_message.dart';
import 'package:hopline/domain/peer.dart';

abstract class MessageStore {
  Future<LocalIdentity?> loadIdentity();

  Future<void> saveIdentity(LocalIdentity identity);

  Future<void> saveMessage(ChatMessage message);

  Future<List<ChatMessage>> loadMessages();

  Future<void> updateMessage(ChatMessage message);

  Future<void> savePeer(PeerRecord peer);

  Future<List<PeerRecord>> loadPeers();

  Future<void> saveOutbox(String id, String envelopeJson);

  Future<void> removeOutbox(String id);

  Future<Map<String, String>> loadOutbox();

  Future<void> saveRelay(String id, String envelopeJson);

  Future<void> removeRelay(String id);

  Future<Map<String, String>> loadRelay();

  Future<void> addSeen(String id);

  Future<Set<String>> loadSeen();

  Future<void> saveBroadcastKey(String ownerId, Uint8List key);

  Future<Map<String, Uint8List>> loadBroadcastKeys();

  Future<void> close();
}
