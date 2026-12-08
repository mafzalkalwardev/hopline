import 'dart:typed_data';

enum PeerLink { direct, relayed, lost }

class PeerRecord {
  const PeerRecord({
    required this.deviceId,
    required this.displayName,
    required this.hops,
    required this.path,
    required this.direct,
    required this.lastSeenMillis,
    this.publicKey,
  });

  final String deviceId;
  final String displayName;
  final Uint8List? publicKey;
  final int hops;
  final List<String> path;
  final bool direct;
  final int lastSeenMillis;

  PeerLink get link {
    if (direct) {
      return PeerLink.direct;
    }
    if (hops > 1) {
      return PeerLink.relayed;
    }
    return PeerLink.lost;
  }

  PeerRecord copy({
    String? displayName,
    Uint8List? publicKey,
    int? hops,
    List<String>? path,
    bool? direct,
    int? lastSeenMillis,
  }) {
    return PeerRecord(
      deviceId: deviceId,
      displayName: displayName ?? this.displayName,
      publicKey: publicKey ?? this.publicKey,
      hops: hops ?? this.hops,
      path: path ?? this.path,
      direct: direct ?? this.direct,
      lastSeenMillis: lastSeenMillis ?? this.lastSeenMillis,
    );
  }
}
