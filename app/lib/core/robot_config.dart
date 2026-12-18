/// Robot link timing. The robot's Bluetooth device is NOT defined in code:
/// the user picks it from a scan on the connection settings screen
/// (ADR-008, ADR-016).
abstract final class RobotConfig {
  /// Connecting and discovering the robot's services over BLE.
  static const Duration connectTimeout = Duration(seconds: 10);

  /// How long one scan for robots runs on the settings screen.
  static const Duration scanDuration = Duration(seconds: 10);

  /// MTU asked for after connecting (best effort).
  static const int bleMtu = 185;

  /// Delay before trying again after a failed or dropped connection.
  static const Duration reconnectDelay = Duration(milliseconds: 500);

  /// How often the link status is re-evaluated.
  static const Duration statusTick = Duration(milliseconds: 100);

  /// Liveness / clock-sync request interval (sent through the adapter).
  static const Duration pingInterval = Duration(seconds: 1);
}

/// The robot as chosen on the settings screen: the Bluetooth LE device
/// found by the scan (ADR-016). Its service and characteristics are the
/// robot team's layout, kept in the adapter (`RobotGatt`).
///
/// Stored and passed around as a `ble://` URI so the link, the settings
/// store and the demo mode keep one address type.
class BleTarget {
  const BleTarget({required this.deviceId, this.deviceName});

  static const String scheme = 'ble';
  static const String robotHost = 'robot';

  /// Platform id of the device from the scan (Android: MAC address, iOS:
  /// a UUID the phone assigns).
  final String deviceId;

  /// Advertised name, shown to the user only.
  final String? deviceName;

  Uri toUri() => Uri(
        scheme: scheme,
        host: robotHost,
        queryParameters: <String, String>{
          'id': deviceId,
          if (deviceName != null && deviceName!.isNotEmpty) 'name': deviceName!,
        },
      );

  /// Reads a target back from [toUri]; null when the device id is missing
  /// or invalid.
  static BleTarget? fromUri(Uri uri) {
    if (uri.scheme != scheme || uri.host != robotHost) {
      return null;
    }
    final String id = (uri.queryParameters['id'] ?? '').trim();
    if (!validDeviceId(id)) {
      return null;
    }
    final String name = (uri.queryParameters['name'] ?? '').trim();
    return BleTarget(deviceId: id, deviceName: name.isEmpty ? null : name);
  }
}

/// Address of the in-app demo robot (ADR-015).
final Uri demoRobotAddress = Uri(scheme: BleTarget.scheme, host: 'demo');

/// Parses a stored robot address: a `ble://robot?...` target or the demo
/// robot (`demo` or `ble://demo`). Returns the normalised URI, or null when
/// it is not usable. There are no defaults (ADR-008).
Uri? parseRobotAddress(String input) {
  final String text = input.trim();
  if (text == 'demo') {
    return demoRobotAddress;
  }
  final Uri? uri = Uri.tryParse(text);
  if (uri == null || uri.scheme != BleTarget.scheme) {
    return null;
  }
  if (uri.host == demoRobotAddress.host) {
    return demoRobotAddress;
  }
  return BleTarget.fromUri(uri)?.toUri();
}

bool validDeviceId(String id) => RegExp(r'^[A-Za-z0-9:\-]+$').hasMatch(id);

/// Short text for a saved robot address, for the connection screen.
String describeRobotAddress(String address) {
  final Uri? uri = parseRobotAddress(address);
  if (uri == null) {
    return address;
  }
  if (uri == demoRobotAddress) {
    return 'Demo robot (uygulama içinde taklit)';
  }
  final BleTarget t = BleTarget.fromUri(uri)!;
  return '${t.deviceName ?? 'Adsız cihaz'} · ${t.deviceId}';
}
