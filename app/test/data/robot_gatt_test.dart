// The robot's BLE GATT layout (robot team, 18.12.2026; ADR-016): one value
// per characteristic, UTF-8 text, NA = not measured.
import 'dart:convert';

import 'package:cdtp_app/data/robot/robot_messages.dart';
import 'package:cdtp_app/data/robot/robot_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DateTime now = DateTime(2026, 12, 18, 22);
  late RobotAdapter a;

  setUp(() {
    now = DateTime(2026, 12, 18, 22);
    a = RobotAdapter(now: () => now);
  });

  RobotMessage? put(String uuid, String value) =>
      a.decode(RobotGatt.frame(uuid, utf8.encode(value)));

  test('bytes 52 49 47 48 54 are the RIGHT command', () {
    final RobotMessage? m = a.decode(
        RobotGatt.frame(RobotGatt.command, <int>[0x52, 0x49, 0x47, 0x48, 0x54]));
    expect(m, isA<GloveMessage>());
    expect((m! as GloveMessage).command, GloveCommand.right);
    expect(GloveCommand.right.label, 'Sağa dön');
  });

  test('glove link values', () {
    expect((put(RobotGatt.gloveLink, 'LINK_LOST')! as GloveMessage).link,
        GloveLink.lost);
    expect((put(RobotGatt.gloveLink, 'WAIT_NEUTRAL')! as GloveMessage).link,
        GloveLink.waitNeutral);
    expect((put(RobotGatt.gloveLink, 'SENSOR_INVALID')! as GloveMessage).link,
        GloveLink.sensorInvalid);
  });

  test('NA is null (not measured), never 0', () {
    put(RobotGatt.batteryVoltage, 'NA');
    put(RobotGatt.tilt, 'NA');
    put(RobotGatt.charging, 'NA');
    put(RobotGatt.acceptedPackets, '1250');
    put(RobotGatt.lastPacketAgeMs, 'NA');
    final TelemetryMessage t =
        put(RobotGatt.uptimeMs, '42000')! as TelemetryMessage;
    expect(t.robotTimeMs, 42000);
    expect(t.batteryVoltage, isNull);
    expect(t.batteryPercent, isNull);
    expect(t.tiltDeg, isNull);
    expect(t.charging, isNull);
    expect(t.acceptedPackets, 1250);
    expect(t.lastPacketAgeMs, isNull);
    expect(t.seq, isNull);
  });

  test('only the uptime is a telemetry tick; values ride along', () {
    expect(put(RobotGatt.tilt, '-3.5'), isNull);
    expect(put(RobotGatt.batteryVoltage, '11,84'), isNull);
    final TelemetryMessage t =
        put(RobotGatt.uptimeMs, '1000')! as TelemetryMessage;
    expect(t.tiltDeg, -3.5);
    expect(t.batteryVoltage, 11.84);
  });

  test('a value not updated for over 2 s is not passed on as current', () {
    put(RobotGatt.tilt, '4.0');
    now = now.add(const Duration(milliseconds: 2001));
    final TelemetryMessage t =
        put(RobotGatt.uptimeMs, '3000')! as TelemetryMessage;
    expect(t.tiltDeg, isNull);
  });

  test('charging 0 → 1 is a charging start event', () {
    put(RobotGatt.uptimeMs, '5000');
    expect(put(RobotGatt.charging, '0'), isNull);
    final RobotMessage? e = put(RobotGatt.charging, '1');
    expect(e, isA<RobotEventMessage>());
    expect((e! as RobotEventMessage).name, RobotNames.chargingStarted);
    expect(put(RobotGatt.charging, '1'), isNull); // no second start
  });

  test('a bad uptime is malformed; unknown characteristics are ignored', () {
    expect(() => put(RobotGatt.uptimeMs, 'abc'),
        throwsA(isA<ProtocolException>()));
    expect(put('3c4a00ff-8e6c-4a9f-9c48-7e83b16f4d20', 'x'),
        isA<UnknownMessage>());
  });

  test('reset forgets the previous connection', () {
    put(RobotGatt.tilt, '2.0');
    a.reset();
    final TelemetryMessage t =
        put(RobotGatt.uptimeMs, '100')! as TelemetryMessage;
    expect(t.tiltDeg, isNull);
  });

  test('the JSON placeholder still decodes (demo robot, tests)', () {
    final RobotMessage? m = a.decode(
        '{"type":"hello","robot_id":"r","fw":"1","proto":"0.2"}');
    expect(m, isA<HelloMessage>());
  });
}
