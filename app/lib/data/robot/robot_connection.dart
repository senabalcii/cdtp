import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../core/robot_config.dart';

/// An open link to the robot. The app only sends text produced by
/// `RobotProtocol.encodePing`; there is no way to send motion commands.
abstract class RobotConnection {
  /// Text frames from the robot. Completes when the connection closes.
  Stream<String> get incoming;

  void sendText(String text);

  Future<void> close();
}

/// Opens a connection to [uri] or throws.
typedef RobotConnector = Future<RobotConnection> Function(Uri uri);

/// Default connector: WebSocket over Wi-Fi (ADR-002, ADR-008). The endpoint
/// comes from the connection settings.
Future<RobotConnection> connectWebSocket(Uri uri) async {
  final WebSocketChannel channel = WebSocketChannel.connect(uri);
  try {
    await channel.ready.timeout(RobotConfig.connectTimeout);
  } catch (_) {
    unawaited(channel.sink.close());
    rethrow;
  }
  return _WebSocketRobotConnection(channel);
}

class _WebSocketRobotConnection implements RobotConnection {
  _WebSocketRobotConnection(this._channel)
      // Binary frames are not part of the protocol; pass them on as an empty
      // string so they are counted as malformed instead of silently dropped.
      : incoming = _channel.stream
            .map((Object? frame) => frame is String ? frame : '');

  final WebSocketChannel _channel;

  @override
  final Stream<String> incoming;

  @override
  void sendText(String text) => _channel.sink.add(text);

  @override
  Future<void> close() async {
    await _channel.sink.close();
  }
}
