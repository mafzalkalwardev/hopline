import 'dart:typed_data';

class MeshSendException implements Exception {
  MeshSendException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NeighborEvent {
  const NeighborEvent({required this.deviceId, required this.online});

  final String deviceId;
  final bool online;
}

/// Direct radio links. The router never sees Nearby endpoint ids.
abstract class MeshTransport {
  Set<String> get currentNeighbors;

  void listen({
    required void Function(NeighborEvent event) onNeighbor,
    required void Function(String fromDeviceId, Uint8List bytes) onInbound,
  });

  Future<void> start();

  Future<void> stop();

  /// Restart discovery under a new name. The default keeps the current name.
  Future<void> setDisplayName(String name) async {}

  Future<void> send(String neighborDeviceId, Uint8List bytes);
}
