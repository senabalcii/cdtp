import 'package:cdtp_app/core/robot_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default address is the robot access point', () {
    expect(RobotConfig.defaultHost, '192.168.4.1');
    expect(RobotConfig.defaultPort, 8765);
  });

  test('host only gets default port and path', () {
    expect(parseRobotAddress('192.168.4.1').toString(),
        'ws://192.168.4.1:8765/telemetry');
    expect(parseRobotAddress('  192.168.4.1  ').toString(),
        'ws://192.168.4.1:8765/telemetry');
  });

  test('host:port keeps the port', () {
    expect(parseRobotAddress('192.168.1.34:9000').toString(),
        'ws://192.168.1.34:9000/telemetry');
  });

  test('full URL is kept', () {
    expect(parseRobotAddress('ws://robot.local:8765/telemetry').toString(),
        'ws://robot.local:8765/telemetry');
  });

  test('invalid input returns null', () {
    for (final String s in <String>['', '   ', 'http://x', 'ws://', 'a b']) {
      expect(parseRobotAddress(s), isNull, reason: s);
    }
  });

  test('short format for the field', () {
    expect(formatRobotAddress(parseRobotAddress('192.168.4.1')!), '192.168.4.1');
    expect(formatRobotAddress(parseRobotAddress('10.0.0.2:9000')!),
        'ws://10.0.0.2:9000/telemetry');
  });
}
