import 'dart:typed_data';

import 'package:hopline/transport/mesh_transport.dart';

/// iOS and desktop builds keep the UI and refuse the Android radio.
class UnsupportedMeshTransport implements MeshTransport {
  UnsupportedMeshTransport(this.message);

  final String message;

  @override
  Set<String> get currentNeighbors => const {};

  @override
  void listen({
    required void Function(NeighborEvent event) onNeighbor,
    required void Function(String fromDeviceId, Uint8List bytes) onInbound,
  }) {}

  @override
  Future<void> setDisplayName(String name) async {}

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> send(String neighborDeviceId, Uint8List bytes) async {
    throw MeshSendException(message);
  }
}
