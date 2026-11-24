/// Robot link settings (protocol, not specification thresholds; those live in
/// spec_config.dart).
abstract final class RobotConfig {
  /// Default address when the robot opens its own access point (ADR-002).
  static const String defaultHost = '192.168.4.1';
  static const int defaultPort = 8765;
  static const String path = '/telemetry';

  static const Duration connectTimeout = Duration(seconds: 3);

  /// Delay before trying again after a failed or dropped connection.
  static const Duration reconnectDelay = Duration(milliseconds: 500);

  /// How often the link status is re-evaluated.
  static const Duration statusTick = Duration(milliseconds: 100);

  /// Ping interval for clock synchronisation and liveness.
  static const Duration pingInterval = Duration(seconds: 1);
}

/// Parses what the user typed: `host`, `host:port` or a full `ws://` URL.
/// Returns null when it is not a usable address.
Uri? parseRobotAddress(String input) {
  final String text = input.trim();
  if (text.isEmpty) {
    return null;
  }
  final Uri? uri = Uri.tryParse(text.contains('://') ? text : 'ws://$text');
  if (uri == null || (uri.scheme != 'ws' && uri.scheme != 'wss')) {
    return null;
  }
  if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9.\-]*$').hasMatch(uri.host)) {
    return null;
  }
  if (uri.hasPort && (uri.port < 1 || uri.port > 65535)) {
    return null;
  }
  return uri.replace(
    port: uri.hasPort ? uri.port : RobotConfig.defaultPort,
    path: (uri.path.isEmpty || uri.path == '/') ? RobotConfig.path : uri.path,
  );
}

/// The short form shown in the address field: `host` or `host:port`.
String formatRobotAddress(Uri uri) => uri.port == RobotConfig.defaultPort &&
        uri.path == RobotConfig.path &&
        uri.scheme == 'ws'
    ? uri.host
    : uri.toString();
