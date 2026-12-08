import 'dart:typed_data';

import 'package:hopline/crypto/identity.dart';
import 'package:hopline/domain/chat_message.dart';
import 'package:hopline/domain/peer.dart';
import 'package:hopline/storage/message_store.dart';

class MemoryMessageStore implements MessageStore {
  LocalIdentity? _identity;
  final Map<String, ChatMessage> _messages = {};
  final Map<String, PeerRecord> _peers = {};
  final Map<String, String> _outbox = {};
  final Map<String, String> _relay = {};
  final Set<String> _seen = {};
  final Map<String, Uint8List> _broadcastKeys = {};

  @override
  Future<LocalIdentity?> loadIdentity() async => _identity;

  @override
  Future<void> saveIdentity(LocalIdentity identity) async {
    _identity = identity;
  }

  @override
  Future<void> saveMessage(ChatMessage message) async {
    _messages[message.id] = message;
  }

  @override
  Future<List<ChatMessage>> loadMessages() async {
    final list = _messages.values.toList()
      ..sort((a, b) => a.createdAtMillis.compareTo(b.createdAtMillis));
    return list;
  }

  @override
  Future<void> updateMessage(ChatMessage message) async {
    _messages[message.id] = message;
  }

  @override
  Future<void> savePeer(PeerRecord peer) async {
    _peers[peer.deviceId] = peer;
  }

  @override
  Future<List<PeerRecord>> loadPeers() async => _peers.values.toList();

  @override
  Future<void> saveOutbox(String id, String envelopeJson) async {
    _outbox[id] = envelopeJson;
  }

  @override
  Future<void> removeOutbox(String id) async {
    _outbox.remove(id);
  }

  @override
  Future<Map<String, String>> loadOutbox() async => Map.of(_outbox);

  @override
  Future<void> saveRelay(String id, String envelopeJson) async {
    _relay[id] = envelopeJson;
  }

  @override
  Future<void> removeRelay(String id) async {
    _relay.remove(id);
  }

  @override
  Future<Map<String, String>> loadRelay() async => Map.of(_relay);

  @override
  Future<void> addSeen(String id) async {
    _seen.add(id);
  }

  @override
  Future<Set<String>> loadSeen() async => Set.of(_seen);

  @override
  Future<void> saveBroadcastKey(String ownerId, Uint8List key) async {
    _broadcastKeys[ownerId] = Uint8List.fromList(key);
  }

  @override
  Future<Map<String, Uint8List>> loadBroadcastKeys() async {
    return _broadcastKeys.map(
      (key, value) => MapEntry(key, Uint8List.fromList(value)),
    );
  }

  @override
  Future<void> close() async {}
}
