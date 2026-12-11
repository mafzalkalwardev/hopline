import 'package:permission_handler/permission_handler.dart';

import 'package:hopline/protocol/limits.dart';

/// Permissions to request for the mesh radio on this Android SDK.
///
/// [Permission.nearbyWifiDevices] exists only on API 33 and newer.
/// Asking for it on Android 11 reports a denial and must not warn the user.
List<Permission> meshPermissionsForSdk(int sdkInt) {
  final permissions = <Permission>[
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
    Permission.bluetoothAdvertise,
    Permission.locationWhenInUse,
  ];
  if (sdkInt >= ProtocolLimits.nearbyWifiSdk) {
    permissions.add(Permission.nearbyWifiDevices);
    permissions.add(Permission.notification);
  }
  return permissions;
}

/// Empty when the Wi-Fi permission does not apply or was granted.
String nearbyWifiWarning({required int sdkInt, required bool granted}) {
  if (sdkInt < ProtocolLimits.nearbyWifiSdk || granted) {
    return '';
  }
  return ' Nearby Wi-Fi permission was not granted, so Wi-Fi Direct may stay off.';
}
