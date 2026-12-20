import 'dart:async';
import 'dart:convert';

import 'package:cdtp_app/data/robot/robot_connection.dart';
import 'package:cdtp_app/data/robot/robot_protocol.dart';

/// In-memory robot connection for tests.
class FakeConnection implements RobotConnection {
  final StreamController<String> _frames = StreamController<String>();
  final List<String> sent = <String>[];
  bool closed = false;

  @override
  Stream<String> get incoming => _frames.stream;

  @override
  void sendText(String text) => sent.add(text);

  @override
  Future<void> close() async {
    closed = true;
    unawaited(_frames.close());
  }

  /// Robot closes the socket.
  void drop() => unawaited(_frames.close());

  void pushRaw(String raw) => _frames.add(raw);

  void push(Map<String, Object?> message) => _frames.add(jsonEncode(message));

  void hello({String robotId = 'team-07'}) => push(<String, Object?>{
        'type': 'hello',
        'robot_id': robotId,
        'fw': '0.3.1',
        'proto': '0.2',
      });

  void telemetry(int seq, {int tMs = 0, bool charging = false}) =>
      push(<String, Object?>{
        'type': 'telemetry',
        'seq': seq,
        't_ms': tMs,
        'battery': <String, Object?>{
          'percent': 82,
          'voltage': 11.6,
          'charging': charging,
        },
        'tilt_deg': -1.8,
        'yaw_deg': 12.4,
        'state': 'balancing',
      });

  /// One value of the robot's GATT layout, as the BLE connection passes it
  /// on (ADR-016).
  void gatt(String characteristic, String value) =>
      _frames.add(RobotGatt.frame(characteristic, utf8.encode(value)));

  /// Decoded messages the app sent.
  List<Map<String, Object?>> get sentMessages => sent
      .map((String s) => jsonDecode(s) as Map<String, Object?>)
      .toList();
}

/// Connector that hands out [FakeConnection]s and records the URIs.
class FakeRobot {
  final List<FakeConnection> connections = <FakeConnection>[];
  final List<Uri> uris = <Uri>[];
  bool failNext = false;

  int get attempts => uris.length;

  FakeConnection get last => connections.last;

  Future<RobotConnection> connect(Uri uri) async {
    uris.add(uri);
    if (failNext) {
      failNext = false;
      throw StateError('unreachable');
    }
    final FakeConnection connection = FakeConnection();
    connections.add(connection);
    return connection;
  }
}
