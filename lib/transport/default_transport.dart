import 'dart:io';

import 'package:hopline/transport/mesh_transport.dart';
import 'package:hopline/transport/nearby_transport.dart';
import 'package:hopline/transport/unsupported_transport.dart';

const iosRadioLimit =
    'Nearby Connections is Android-only. This iOS build keeps local chats and does not join the Android mesh. Apple Multipeer Connectivity would be a different network and would not exchange packets with these phones.';

MeshTransport defaultTransport(String deviceId, String displayName) {
  if (Platform.isAndroid) {
    return NearbyMeshTransport(deviceId: deviceId, displayName: displayName);
  }
  return UnsupportedMeshTransport(iosRadioLimit);
}
