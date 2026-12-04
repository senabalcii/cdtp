import 'dart:async';
import 'dart:convert';

import '../data/robot/robot_connection.dart';
import 'demo_world.dart';

/// In-app robot for the demo mode (ADR-015): speaks the same placeholder
/// JSON as `tools/mock_robot` (hello, 1 Hz telemetry, charging events,
/// pong) with values from [DemoWorld], so the robot data and the demo
/// camera tell the same story.
class DemoRobotConnection implements RobotConnection {
  DemoRobotConnection(this.world) : _born = world.now() {
    scheduleMicrotask(() {
      _emit(<String, Object?>{
        'type': 'hello',
        'robot_id': 'demo',
        'fw': 'demo-1.0',
        'proto': '0.2',
      });
      _telemetry();
    });
    _telemetryTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _telemetry());
    _eventTimer =
        Timer.periodic(const Duration(milliseconds: 100), (_) => _events());
  }

  final DemoWorld world;
  final DateTime _born;
  final StreamController<String> _out = StreamController<String>();
  Timer? _telemetryTimer;
  Timer? _eventTimer;
  int _seq = 0;
  bool _announcedCharging = false;
  bool _closed = false;

  int get _robotMs => world.now().difference(_born).inMilliseconds;

  @override
  Stream<String> get incoming => _out.stream;

  void _emit(Map<String, Object?> message) {
    if (!_closed) {
      _out.add(jsonEncode(message));
    }
  }

  void _telemetry() {
    final DemoScene s = world.sceneNow();
    _emit(<String, Object?>{
      'type': 'telemetry',
      'seq': _seq++,
      't_ms': _robotMs,
      'battery': <String, Object?>{
        'percent': 82,
        'voltage': 12.2,
        // Telemetry never reports a change before its event went out.
        'charging': _announcedCharging,
      },
      'tilt_deg': double.parse(s.tiltDeg.toStringAsFixed(1)),
      'yaw_deg': double.parse(s.headingDeg.toStringAsFixed(1)),
      'state': s.state,
    });
  }

  void _events() {
    final bool charging = world.sceneNow().charging;
    if (charging != _announcedCharging) {
      _announcedCharging = charging;
      _emit(<String, Object?>{
        'type': 'event',
        'name': charging ? 'charging_started' : 'charging_stopped',
        't_ms': _robotMs,
      });
    }
  }

  @override
  void sendText(String text) {
    try {
      final Object? msg = jsonDecode(text);
      if (msg is Map && msg['type'] == 'ping') {
        _emit(<String, Object?>{
          'type': 'pong',
          't_ms': msg['t_ms'],
          'robot_t_ms': _robotMs,
        });
      }
    } on FormatException {
      // Not a ping: ignored like the mock robot does.
    }
  }

  @override
  Future<void> close() async {
    _closed = true;
    _telemetryTimer?.cancel();
    _eventTimer?.cancel();
    await _out.close();
  }
}
