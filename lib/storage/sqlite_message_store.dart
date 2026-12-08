import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:hopline/crypto/identity.dart';
import 'package:hopline/domain/chat_message.dart';
import 'package:hopline/domain/peer.dart';
import 'package:hopline/storage/message_store.dart';

class SqliteMessageStore implements MessageStore {
  SqliteMessageStore(this._db);

  final Database _db;

  static Future<SqliteMessageStore> openFile(String path) async {
    final db = await openDatabase(
      path,
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE messages ADD COLUMN image_blob BLOB');
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE identity (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  device_id TEXT NOT NULL,
  display_name TEXT NOT NULL,
  public_key BLOB NOT NULL,
  private_key BLOB NOT NULL,
  broadcast_key BLOB NOT NULL,
  theme_mode TEXT NOT NULL
)''');
        await db.execute('''
CREATE TABLE peers (
  device_id TEXT PRIMARY KEY,
  display_name TEXT NOT NULL,
  public_key BLOB,
  hops INTEGER NOT NULL,
  path_json TEXT NOT NULL,
  direct INTEGER NOT NULL,
  last_seen INTEGER NOT NULL
)''');
        await db.execute('''
CREATE TABLE messages (
  id TEXT PRIMARY KEY,
  chat_id TEXT NOT NULL,
  origin_id TEXT NOT NULL,
  body TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  status TEXT NOT NULL,
  direction TEXT NOT NULL,
  hop_count INTEGER NOT NULL,
  path_json TEXT NOT NULL,
  kind TEXT NOT NULL,
  sealed_json TEXT,
  image_blob BLOB
)''');
        await db.execute(
          'CREATE INDEX messages_chat ON messages (chat_id, created_at)',
        );
        await db.execute('''
CREATE TABLE outbox (
  id TEXT PRIMARY KEY,
  envelope_json TEXT NOT NULL
)''');
        await db.execute('''
CREATE TABLE relay_queue (
  id TEXT PRIMARY KEY,
  envelope_json TEXT NOT NULL
)''');
        await db.execute('''
CREATE TABLE seen (
  id TEXT PRIMARY KEY
)''');
        await db.execute('''
CREATE TABLE broadcast_keys (
  owner_id TEXT PRIMARY KEY,
  key BLOB NOT NULL
)''');
      },
    );
    return SqliteMessageStore(db);
  }

  static Future<SqliteMessageStore> openDefault() async {
    final dir = await getDatabasesPath();
    return openFile(p.join(dir, 'hopline.db'));
  }

  @override
  Future<void> close() => _db.close();

  @override
  Future<LocalIdentity?> loadIdentity() async {
    final rows = await _db.query('identity', limit: 1);
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    return LocalIdentity(
      deviceId: row['device_id']! as String,
      displayName: row['display_name']! as String,
      publicKey: _blob(row['public_key']),
      privateKey: _blob(row['private_key']),
      broadcastKey: _blob(row['broadcast_key']),
      themeMode: row['theme_mode']! as String,
    );
  }

  @override
  Future<void> saveIdentity(LocalIdentity identity) async {
    await _db.insert('identity', {
      'id': 1,
      'device_id': identity.deviceId,
      'display_name': identity.displayName,
      'public_key': identity.publicKey,
      'private_key': identity.privateKey,
      'broadcast_key': identity.broadcastKey,
      'theme_mode': identity.themeMode,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveMessage(ChatMessage message) => updateMessage(message);

  @override
  Future<void> updateMessage(ChatMessage message) async {
    await _db.insert('messages', {
      'id': message.id,
      'chat_id': message.chatId,
      'origin_id': message.originId,
      'body': message.text,
      'created_at': message.createdAtMillis,
      'status': message.status,
      'direction': message.direction,
      'hop_count': message.hopCount,
      'path_json': jsonEncode(message.path),
      'kind': message.kind,
      'sealed_json': message.sealedJson,
      'image_blob': message.imageBytes,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<ChatMessage>> loadMessages() async {
    final rows = await _db.query('messages', orderBy: 'created_at ASC');
    return rows.map(_message).toList();
  }

  @override
  Future<void> savePeer(PeerRecord peer) async {
    await _db.insert('peers', {
      'device_id': peer.deviceId,
      'display_name': peer.displayName,
      'public_key': peer.publicKey,
      'hops': peer.hops,
      'path_json': jsonEncode(peer.path),
      'direct': peer.direct ? 1 : 0,
      'last_seen': peer.lastSeenMillis,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<PeerRecord>> loadPeers() async {
    final rows = await _db.query('peers');
    return rows.map((row) {
      final key = row['public_key'];
      return PeerRecord(
        deviceId: row['device_id']! as String,
        displayName: row['display_name']! as String,
        publicKey: key == null ? null : _blob(key),
        hops: row['hops']! as int,
        path: _path(row['path_json']! as String),
        direct: (row['direct']! as int) == 1,
        lastSeenMillis: row['last_seen']! as int,
      );
    }).toList();
  }

  @override
  Future<void> saveOutbox(String id, String envelopeJson) async {
    await _db.insert('outbox', {
      'id': id,
      'envelope_json': envelopeJson,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> removeOutbox(String id) async {
    await _db.delete('outbox', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<Map<String, String>> loadOutbox() async {
    final rows = await _db.query('outbox');
    return {
      for (final row in rows)
        row['id']! as String: row['envelope_json']! as String,
    };
  }

  @override
  Future<void> saveRelay(String id, String envelopeJson) async {
    await _db.insert('relay_queue', {
      'id': id,
      'envelope_json': envelopeJson,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> removeRelay(String id) async {
    await _db.delete('relay_queue', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<Map<String, String>> loadRelay() async {
    final rows = await _db.query('relay_queue');
    return {
      for (final row in rows)
        row['id']! as String: row['envelope_json']! as String,
    };
  }

  @override
  Future<void> addSeen(String id) async {
    await _db.insert('seen', {
      'id': id,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  @override
  Future<Set<String>> loadSeen() async {
    final rows = await _db.query('seen');
    return rows.map((row) => row['id']! as String).toSet();
  }

  @override
  Future<void> saveBroadcastKey(String ownerId, Uint8List key) async {
    await _db.insert('broadcast_keys', {
      'owner_id': ownerId,
      'key': key,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<Map<String, Uint8List>> loadBroadcastKeys() async {
    final rows = await _db.query('broadcast_keys');
    return {
      for (final row in rows)
        row['owner_id']! as String: _blob(row['key']),
    };
  }

  ChatMessage _message(Map<String, Object?> row) {
    return ChatMessage(
      id: row['id']! as String,
      chatId: row['chat_id']! as String,
      originId: row['origin_id']! as String,
      text: row['body']! as String,
      createdAtMillis: row['created_at']! as int,
      status: row['status']! as String,
      direction: row['direction']! as String,
      hopCount: row['hop_count']! as int,
      path: _path(row['path_json']! as String),
      kind: row['kind']! as String,
      sealedJson: row['sealed_json'] as String?,
      imageBytes: row['image_blob'] == null ? null : _blob(row['image_blob']),
    );
  }
}

Uint8List _blob(Object? value) {
  if (value is Uint8List) {
    return value;
  }
  if (value is List<int>) {
    return Uint8List.fromList(value);
  }
  throw StateError('Expected a blob');
}

List<String> _path(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! List) {
    return const [];
  }
  return decoded.map((entry) => entry.toString()).toList();
}
