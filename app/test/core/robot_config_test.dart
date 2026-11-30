import 'package:cdtp_app/core/robot_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseRobotAddress (no defaults, ADR-008)', () {
    const Map<String, String> valid = <String, String>{
      '10.0.0.5:9000': 'ws://10.0.0.5:9000/',
      '  10.0.0.5:9000  ': 'ws://10.0.0.5:9000/',
      '10.0.0.5:9000/telemetry': 'ws://10.0.0.5:9000/telemetry',
      'robot.local:81/a/b': 'ws://robot.local:81/a/b',
      'ws://192.168.4.1:8765/telemetry': 'ws://192.168.4.1:8765/telemetry',
      'wss://robot.example:8443/x': 'wss://robot.example:8443/x',
    };
    for (final MapEntry<String, String> e in valid.entries) {
      test('"${e.key}" → ${e.value}', () {
        expect(parseRobotAddress(e.key).toString(), e.value);
      });
    }

    const List<String> invalid = <String>[
      '',
      '   ',
      '192.168.4.1', // port is required: no default
      'robot.local',
      'ws://192.168.4.1/telemetry',
      'http://10.0.0.5:9000',
      '10.0.0.5:0',
      '10.0.0.5:65536',
      '10.0.0.5:port',
      ':9000',
      'a b:9000',
      'robot_1:9000',
    ];
    for (final String input in invalid) {
      test('"$input" is rejected', () {
        expect(parseRobotAddress(input), isNull);
      });
    }
  });

  group('buildRobotEndpoint (settings fields)', () {
    test('host + port + path', () {
      expect(
          buildRobotEndpoint(host: '10.0.0.5', port: '9000', path: '/telemetry')
              .toString(),
          'ws://10.0.0.5:9000/telemetry');
    });

    test('empty path is the root; missing slash is added', () {
      expect(buildRobotEndpoint(host: 'r.local', port: '81', path: '').toString(),
          'ws://r.local:81/');
      expect(buildRobotEndpoint(host: 'r.local', port: '81', path: 'data').toString(),
          'ws://r.local:81/data');
    });

    test('missing or invalid values give null', () {
      expect(buildRobotEndpoint(host: '', port: '9000', path: ''), isNull);
      expect(buildRobotEndpoint(host: '10.0.0.5', port: '', path: ''), isNull);
      expect(buildRobotEndpoint(host: '10.0.0.5', port: '70000', path: ''), isNull);
      expect(buildRobotEndpoint(host: 'a b', port: '9000', path: ''), isNull);
      expect(buildRobotEndpoint(host: '10.0.0.5', port: '9000', path: '/a b'),
          isNull);
    });
  });
}
