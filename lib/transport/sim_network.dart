import 'dart:typed_data';

import 'package:hopline/transport/mesh_transport.dart';

/// In-memory links. Delivery runs inside [MeshTransport.send] before it returns.
class SimNetwork {
  final Map<String, InMemoryTransport> _nodes = {};
  final Map<String, Set<String>> _links = {};

  /// Return true to drop this frame once. Used to lose a single ack.
  bool Function(Uint8List bytes)? dropOnce;
  bool _dropped = false;

  /// Return a replacement frame once, or null to leave the frame alone.
  Uint8List? Function(Uint8List bytes)? rewriteOnce;
  bool _rewritten = false;

  InMemoryTransport open(String deviceId) {
    final existing = _nodes[deviceId];
    if (existing != null) {
      return existing;
    }
    final transport = InMemoryTransport(this, deviceId);
    _nodes[deviceId] = transport;
    for (final other in _links[deviceId] ?? const <String>{}) {
      transport.noteUp(other);
      _nodes[other]?.noteUp(deviceId);
    }
    return transport;
  }

  void link(String a, String b) {
    if (a == b) {
      return;
    }
    _links.putIfAbsent(a, () => {}).add(b);
    _links.putIfAbsent(b, () => {}).add(a);
    _nodes[a]?.noteUp(b);
    _nodes[b]?.noteUp(a);
  }

  void unlink(String a, String b) {
    _links[a]?.remove(b);
    _links[b]?.remove(a);
    _nodes[a]?.noteDown(b);
    _nodes[b]?.noteDown(a);
  }

  void deliver(String from, String to, Uint8List bytes) {
    if (!_dropped && dropOnce != null && dropOnce!(bytes)) {
      _dropped = true;
      return;
    }
    var outgoing = bytes;
    if (!_rewritten && rewriteOnce != null) {
      final replaced = rewriteOnce!(bytes);
      if (replaced != null) {
        _rewritten = true;
        outgoing = replaced;
      }
    }
    _nodes[to]?.receive(from, outgoing);
  }
}

class InMemoryTransport implements MeshTransport {
  InMemoryTransport(this.network, this.localId);

  final SimNetwork network;
  final String localId;
  final Set<String> _neighbors = {};
  void Function(NeighborEvent event)? _onNeighbor;
  void Function(String fromDeviceId, Uint8List bytes)? _onInbound;

  @override
  Set<String> get currentNeighbors => Set.unmodifiable(_neighbors);

  @override
  void listen({
    required void Function(NeighborEvent event) onNeighbor,
    required void Function(String fromDeviceId, Uint8List bytes) onInbound,
  }) {
    _onNeighbor = onNeighbor;
    _onInbound = onInbound;
  }

  void noteUp(String deviceId) {
    final added = _neighbors.add(deviceId);
    if (added) {
      _onNeighbor?.call(NeighborEvent(deviceId: deviceId, online: true));
    }
  }

  void noteDown(String deviceId) {
    final removed = _neighbors.remove(deviceId);
    if (removed) {
      _onNeighbor?.call(NeighborEvent(deviceId: deviceId, online: false));
    }
  }

  void receive(String from, Uint8List bytes) {
    _onInbound?.call(from, bytes);
  }

  @override
  Future<void> setDisplayName(String name) async {}

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> send(String neighborDeviceId, Uint8List bytes) async {
    if (!_neighbors.contains(neighborDeviceId)) {
      throw MeshSendException('Not linked to $neighborDeviceId');
    }
    network.deliver(localId, neighborDeviceId, bytes);
  }
}
