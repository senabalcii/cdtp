import 'package:flutter/services.dart';

/// Small native helpers the plugins do not cover (MD-6): free storage and
/// opening the app's settings page (camera permission). Implemented in
/// `MainActivity.kt` and `AppDelegate.swift` on the channel [channelName].
abstract interface class DeviceServices {
  /// Free bytes on the storage that holds the app's files, or null when
  /// it cannot be read.
  Future<int?> freeBytes();

  /// Opens the system settings page of this app.
  Future<void> openAppSettings();
}

const String channelName = 'edu.yildiz.cdtp/device';

class ChannelDeviceServices implements DeviceServices {
  const ChannelDeviceServices();

  static const MethodChannel _channel = MethodChannel(channelName);

  @override
  Future<int?> freeBytes() async {
    try {
      final Object? value = await _channel.invokeMethod<Object>('freeBytes');
      return value is int ? value : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } catch (_) {
      // Nothing more the app can do.
    }
  }
}
