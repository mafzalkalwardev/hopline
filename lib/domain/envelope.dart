import 'dart:convert';
import 'dart:typed_data';

import 'package:hopline/protocol/limits.dart';

enum MessageKind { dm, broadcast, ack, announce, keywrap, image }

MessageKind messageKindFromName(String name) {
  for (final kind in MessageKind.values) {
    if (kind.name == name) {
      return kind;
    }
  }
  throw const FormatException('Unknown message kind');
}

/// Routing record. Relays may change [ttl], [hops], and [path] only.
class Envelope {
  const Envelope({
    required this.id,
    required this.originId,
    required this.destinationId,
    required this.ttl,
    required this.hops,
    required this.path,
    required this.kind,
    required this.payload,
    this.version = ProtocolLimits.version,
    this.ackFor,
    this.senderPublicKey,
    this.ephemeralPublicKey,
    this.nonce,
    this.mac,
    this.imageId,
    this.chunkIndex = 0,
    this.chunkCount = 0,
  });

  final int version;
  final String id;
  final String originId;
  final String? destinationId;
  final int ttl;
  final int hops;
  final List<String> path;
  final MessageKind kind;
  final Uint8List payload;
  final String? ackFor;
  final Uint8List? senderPublicKey;
  final Uint8List? ephemeralPublicKey;
  final Uint8List? nonce;
  final Uint8List? mac;
  final String? imageId;
  final int chunkIndex;
  final int chunkCount;

  Envelope copyWith({
    int? ttl,
    int? hops,
    List<String>? path,
    Uint8List? payload,
  }) {
    return Envelope(
      version: version,
      id: id,
      originId: originId,
      destinationId: destinationId,
      ttl: ttl ?? this.ttl,
      hops: hops ?? this.hops,
      path: path ?? this.path,
      kind: kind,
      payload: payload ?? this.payload,
      ackFor: ackFor,
      senderPublicKey: senderPublicKey,
      ephemeralPublicKey: ephemeralPublicKey,
      nonce: nonce,
      mac: mac,
      imageId: imageId,
      chunkIndex: chunkIndex,
      chunkCount: chunkCount,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'v': version,
      'id': id,
      'origin': originId,
      'dest': destinationId,
      'ttl': ttl,
      'hops': hops,
      'path': path,
      'kind': kind.name,
      'ackFor': ackFor,
      'payload': base64Encode(payload),
      'senderPub': senderPublicKey == null
          ? null
          : base64Encode(senderPublicKey!),
      'ephPub': ephemeralPublicKey == null
          ? null
          : base64Encode(ephemeralPublicKey!),
      'nonce': nonce == null ? null : base64Encode(nonce!),
      'mac': mac == null ? null : base64Encode(mac!),
      'imageId': imageId,
      'chunk': chunkIndex,
      'chunks': chunkCount,
    };
  }

  Uint8List encode() {
    return Uint8List.fromList(utf8.encode(jsonEncode(toJson())));
  }

  static Envelope decode(Uint8List bytes) {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) {
      throw const FormatException('Envelope is not an object');
    }
    return fromJson(decoded.cast<String, Object?>());
  }

  static Envelope fromJson(Map<String, Object?> json) {
    final pathRaw = json['path'];
    if (pathRaw is! List) {
      throw const FormatException('Envelope path is missing');
    }
    return Envelope(
      version: json['v'] as int? ?? 0,
      id: json['id'] as String? ?? '',
      originId: json['origin'] as String? ?? '',
      destinationId: json['dest'] as String?,
      ttl: json['ttl'] as int? ?? -1,
      hops: json['hops'] as int? ?? 0,
      path: pathRaw.map((entry) => entry.toString()).toList(),
      kind: messageKindFromName(json['kind'] as String? ?? ''),
      payload: _b64(json['payload']),
      ackFor: json['ackFor'] as String?,
      senderPublicKey: _optionalB64(json['senderPub']),
      ephemeralPublicKey: _optionalB64(json['ephPub']),
      nonce: _optionalB64(json['nonce']),
      mac: _optionalB64(json['mac']),
      imageId: json['imageId'] as String?,
      chunkIndex: json['chunk'] as int? ?? 0,
      chunkCount: json['chunks'] as int? ?? 0,
    );
  }

  static Envelope fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Envelope is not an object');
    }
    return fromJson(decoded.cast<String, Object?>());
  }

  String toJsonString() => jsonEncode(toJson());
}

Uint8List _b64(Object? value) {
  if (value is! String || value.isEmpty) {
    return Uint8List(0);
  }
  return Uint8List.fromList(base64Decode(value));
}

Uint8List? _optionalB64(Object? value) {
  if (value is! String || value.isEmpty) {
    return null;
  }
  return Uint8List.fromList(base64Decode(value));
}
