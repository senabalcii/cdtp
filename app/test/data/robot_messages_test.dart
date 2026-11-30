import 'dart:convert';

import 'package:cdtp_app/data/robot/robot_messages.dart';
import 'package:cdtp_app/data/robot/robot_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseRobotMessage (protocol v0.2)', () {
    test('hello', () {
      final RobotMessage m = parseRobotMessage(
          '{"type":"hello","robot_id":"team-07","fw":"0.3.1","proto":"0.2"}');
      expect(m, isA<HelloMessage>());
      final HelloMessage h = m as HelloMessage;
      expect(h.robotId, 'team-07');
      expect(h.firmware, '0.3.1');
      expect(h.protocol, '0.2');
    });

    test('telemetry with all fields', () {
      final TelemetryMessage t = parseRobotMessage(jsonEncode(<String, Object?>{
        'type': 'telemetry',
        'seq': 1234,
        't_ms': 5234100,
        'battery': <String, Object?>{'percent': 82, 'voltage': 11.6, 'charging': false},
        'tilt_deg': -1.8,
        'yaw_deg': 12.4,
        'state': 'balancing',
      })) as TelemetryMessage;
      expect(t.seq, 1234);
      expect(t.robotTimeMs, 5234100);
      expect(t.batteryPercent, 82);
      expect(t.batteryVoltage, 11.6);
      expect(t.charging, isFalse);
      expect(t.tiltDeg, -1.8);
      expect(t.yawDeg, 12.4);
      expect(t.state, 'balancing');
    });

    test('telemetry without optional fields (v0.1 robot)', () {
      final TelemetryMessage t = parseRobotMessage(
              '{"type":"telemetry","seq":1,"t_ms":0,"battery":{"percent":50,"charging":true},"tilt_deg":0}')
          as TelemetryMessage;
      expect(t.yawDeg, isNull);
      expect(t.state, isNull);
      expect(t.batteryVoltage, isNull);
      expect(t.charging, isTrue);
      expect(t.tiltDeg, 0.0);
    });

    test('integral doubles are accepted as integers', () {
      final TelemetryMessage t = parseRobotMessage(
              '{"type":"telemetry","seq":3.0,"t_ms":10.0,"battery":{"percent":82.0,"charging":false},"tilt_deg":1}')
          as TelemetryMessage;
      expect(t.seq, 3);
      expect(t.batteryPercent, 82);
    });

    test('event', () {
      final RobotEventMessage e = parseRobotMessage(
              '{"type":"event","name":"charging_started","t_ms":8000}')
          as RobotEventMessage;
      expect(e.name, 'charging_started');
      expect(e.robotTimeMs, 8000);
    });

    test('pong with and without robot clock', () {
      final PongMessage p = parseRobotMessage(
          '{"type":"pong","t_ms":42,"robot_t_ms":9000}') as PongMessage;
      expect(p.echoMs, 42);
      expect(p.robotTimeMs, 9000);
      final PongMessage old =
          parseRobotMessage('{"type":"pong","t_ms":42}') as PongMessage;
      expect(old.robotTimeMs, isNull);
    });

    test('unknown type is not an error', () {
      expect(parseRobotMessage('{"type":"future_thing"}'), isA<UnknownMessage>());
    });

    test('malformed frames throw ProtocolException', () {
      for (final String raw in <String>[
        '{"type": "telemetry", "seq": 5, BROKEN',
        '[1,2,3]',
        'null',
        '{"seq": 1}',
        '{"type":"telemetry","seq":7,"t_ms":0,"state":"balancing"}',
        '{"type":"telemetry","seq":"x","t_ms":0,"battery":{"percent":1,"charging":false},"tilt_deg":0}',
        '{"type":"telemetry","seq":1,"t_ms":0,"battery":{"percent":1,"charging":"yes"},"tilt_deg":0}',
        '{"type":"telemetry","seq":1.5,"t_ms":0,"battery":{"percent":1,"charging":false},"tilt_deg":0}',
        '{"type":"hello","robot_id":1,"fw":"x","proto":"0.2"}',
      ]) {
        expect(() => parseRobotMessage(raw), throwsA(isA<ProtocolException>()),
            reason: raw);
      }
    });
  });

  test('the only outgoing message is ping (no motion commands, spec 5.1)', () {
    final Map<String, Object?> ping =
        jsonDecode(const JsonRobotProtocol().encodePing(123)) as Map<String, Object?>;
    expect(ping, <String, Object?>{'type': 'ping', 't_ms': 123});
  });
}
