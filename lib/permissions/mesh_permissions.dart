import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class PermissionOutcome {
  const PermissionOutcome({required this.granted, required this.message});

  final bool granted;
  final String message;
}

abstract class MeshPermissions {
  Future<PermissionOutcome> request();
}

class AllowPermissions implements MeshPermissions {
  const AllowPermissions({this.message = 'Looking for nearby phones.'});

  final String message;

  @override
  Future<PermissionOutcome> request() async {
    return PermissionOutcome(granted: true, message: message);
  }
}

class AndroidMeshPermissions implements MeshPermissions {
  const AndroidMeshPermissions();

  @override
  Future<PermissionOutcome> request() async {
    if (!Platform.isAndroid) {
      return const PermissionOutcome(
        granted: false,
        message:
            'Nearby Connections is an Android radio. iOS keeps chats on this phone and does not join the mesh.',
      );
    }
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.bluetoothAdvertise,
      Permission.locationWhenInUse,
      Permission.nearbyWifiDevices,
    ].request();
    final bluetoothOk =
        _ok(statuses[Permission.bluetoothScan]) &&
        _ok(statuses[Permission.bluetoothConnect]) &&
        _ok(statuses[Permission.bluetoothAdvertise]);
    final locationOk = _ok(statuses[Permission.locationWhenInUse]);
    if (!bluetoothOk || !locationOk) {
      return const PermissionOutcome(
        granted: false,
        message:
            'Hopline needs Bluetooth and location permission to find nearby phones. Turn location services on as well, or Nearby drops the link.',
      );
    }
    final wifi = statuses[Permission.nearbyWifiDevices];
    final wifiNote = wifi == null || _ok(wifi)
        ? ''
        : ' Nearby Wi-Fi permission was not granted, so Wi-Fi Direct may stay off.';
    return PermissionOutcome(
      granted: true,
      message: 'Looking for nearby phones.$wifiNote',
    );
  }
}

bool _ok(PermissionStatus? status) {
  if (status == null) {
    return false;
  }
  return status.isGranted || status.isLimited || status.isProvisional;
}
