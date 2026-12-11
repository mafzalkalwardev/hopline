import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

import 'package:hopline/permissions/permission_plan.dart';
import 'package:hopline/radio/mesh_platform.dart';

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

typedef PermissionRequester =
    Future<Map<Permission, PermissionStatus>> Function(List<Permission> permissions);

class AndroidMeshPermissions implements MeshPermissions {
  AndroidMeshPermissions({this.sdkInt, this.requester});

  /// Injected in tests. Production reads the device SDK.
  final int? sdkInt;
  final PermissionRequester? requester;

  @override
  Future<PermissionOutcome> request() async {
    if (!Platform.isAndroid && sdkInt == null) {
      return const PermissionOutcome(
        granted: false,
        message:
            'Nearby Connections is an Android radio. iOS keeps chats on this phone and does not join the mesh.',
      );
    }
    final sdk = sdkInt ?? await MeshPlatform.sdkInt();
    final statuses = await (requester ?? _requestDefault)(
      meshPermissionsForSdk(sdk),
    );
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
    final wifiGranted = _ok(statuses[Permission.nearbyWifiDevices]);
    return PermissionOutcome(
      granted: true,
      message:
          'Looking for nearby phones.${nearbyWifiWarning(sdkInt: sdk, granted: wifiGranted)}',
    );
  }
}

Future<Map<Permission, PermissionStatus>> _requestDefault(
  List<Permission> permissions,
) {
  return permissions.request();
}

bool _ok(PermissionStatus? status) {
  if (status == null) {
    return false;
  }
  return status.isGranted || status.isLimited || status.isProvisional;
}
