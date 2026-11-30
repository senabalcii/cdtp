/// Robot link timing. The robot's address, port and path are NOT defined in
/// code: the user enters them on the connection settings screen (ADR-008).
abstract final class RobotConfig {
  static const Duration connectTimeout = Duration(seconds: 3);

  /// Delay before trying again after a failed or dropped connection.
  static const Duration reconnectDelay = Duration(milliseconds: 500);

  /// How often the link status is re-evaluated.
  static const Duration statusTick = Duration(milliseconds: 100);

  /// Liveness / clock-sync request interval (sent through the adapter).
  static const Duration pingInterval = Duration(seconds: 1);
}

/// Builds the endpoint from the three settings fields. Returns null when the
/// host or port is missing or invalid. An empty path means the root `/`.
Uri? buildRobotEndpoint({
  required String host,
  required String port,
  required String path,
  String scheme = 'ws',
}) {
  final String h = host.trim();
  final String p = port.trim();
  String pathText = path.trim();
  if (!_validHost(h)) {
    return null;
  }
  final int? portNumber = int.tryParse(p);
  if (portNumber == null || portNumber < 1 || portNumber > 65535) {
    return null;
  }
  if (pathText.isEmpty) {
    pathText = '/';
  } else if (!pathText.startsWith('/')) {
    pathText = '/$pathText';
  }
  if (pathText.contains(' ')) {
    return null;
  }
  return Uri(scheme: scheme, host: h, port: portNumber, path: pathText);
}

/// Parses a stored or typed endpoint: `ws://host:port/path`,
/// `wss://host:port/path`, `host:port` or `host:port/path`. The port is
/// required; there are no defaults. Returns null when not usable.
Uri? parseRobotAddress(String input) {
  final String text = input.trim();
  if (text.isEmpty) {
    return null;
  }
  final Uri? uri = Uri.tryParse(text.contains('://') ? text : 'ws://$text');
  if (uri == null || (uri.scheme != 'ws' && uri.scheme != 'wss')) {
    return null;
  }
  if (!_validHost(uri.host) || !uri.hasPort) {
    return null;
  }
  if (uri.port < 1 || uri.port > 65535) {
    return null;
  }
  return uri.replace(path: uri.path.isEmpty ? '/' : uri.path);
}

bool _validHost(String host) =>
    RegExp(r'^[A-Za-z0-9][A-Za-z0-9.\-]*$').hasMatch(host);
