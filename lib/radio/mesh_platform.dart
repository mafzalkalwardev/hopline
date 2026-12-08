import 'dart:io';

import 'package:flutter/services.dart';

/// Android radio helpers. On any other OS every call is a no-op.
class MeshPlatform {
  static const _channel = MethodChannel('com.hopline/radio');

  static Future<int> sdkInt() async {
    final value = await _call<int>('sdkInt');
    return value ?? 0;
  }

  static Future<bool> bluetoothEnabled() async {
    final value = await _call<bool>('bluetoothEnabled');
    return value ?? true;
  }

  static Future<bool> locationEnabled() async {
    final value = await _call<bool>('locationEnabled');
    return value ?? true;
  }

  static Future<void> requestEnableBluetooth() async {
    await _call<void>('requestEnableBluetooth');
  }

  static Future<void> requestEnableLocation() async {
    await _call<void>('requestEnableLocation');
  }

  static Future<void> startMeshService() async {
    await _call<void>('startMeshService');
  }

  static Future<void> stopMeshService() async {
    await _call<void>('stopMeshService');
  }

  static Future<bool> serviceRunning() async {
    final value = await _call<bool>('serviceRunning');
    return value ?? false;
  }

  static Future<T?> _call<T>(String method) async {
    if (!Platform.isAndroid) {
      return null;
    }
    try {
      return await _channel.invokeMethod<T>(method);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
