// MD-17 acceptance (Tester, independent of the developer tests):
// no default endpoint in code; endpoint building and parsing rules.
import 'dart:io';

import 'package:cdtp_app/core/robot_config.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_robot.dart';

Map<String, String> _libSources() => <String, String>{
      for (final File f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((File f) => f.path.endsWith('.dart')))
        f.path.replaceAll(r'\', '/'): f.readAsStringSync(),
    };

void main() {
  group('K1: no default IP, port or path in app/lib', () {
    final Map<String, String> source = _libSources();

    test('lib sources are found', () {
      expect(source, isNotEmpty);
      expect(source.keys, contains('lib/core/robot_config.dart'));
    });

    test('no IPv4 literal except inside an example hint (ör.)', () {
      final RegExp ip = RegExp(r'\b\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}\b');
      final List<String> offending = <String>[
        for (final MapEntry<String, String> e in source.entries)
          for (final String line in e.value.split('\n'))
            if (ip.hasMatch(line) && !line.contains('ör.')) '${e.key}: $line',
      ];
      expect(offending, isEmpty);
    });

    test('no old default port or path, no localhost', () {
      final List<String> offending = <String>[
        for (final MapEntry<String, String> e in source.entries)
          for (final String needle in <String>[
            '8765',
            '/telemetry',
            'localhost',
            'defaultHost',
            'defaultPort',
          ])
            if (e.value.contains(needle)) '${e.key}: $needle',
      ];
      expect(offending, isEmpty);
    });

    test('no numeric port given to a Uri in code', () {
      final RegExp portLiteral = RegExp(r'port:\s*\d');
      final List<String> offending = <String>[
        for (final MapEntry<String, String> e in source.entries)
          if (portLiteral.hasMatch(e.value)) e.key,
      ];
      expect(offending, isEmpty);
    });

    test('a fresh controller has no endpoint and does not connect', () {
      fakeAsync((FakeAsync async) {
        final FakeRobot robot = FakeRobot();
        final RobotLinkController c = RobotLinkController(
            connector: robot.connect, store: MemoryAddressStore());
        c.loadSavedAddress();
        async.flushMicrotasks();
        expect(c.addressText, isEmpty);
        expect(c.hasEndpoint, isFalse);
        expect(c.connect(c.addressText), isFalse);
        async.flushMicrotasks();
        expect(robot.attempts, 0);
        c.dispose();
      });
    });
  });

  group('K2: port range 1–65535', () {
    const Map<String, bool> ports = <String, bool>{
      '1': true,
      '65535': true,
      ' 9000 ': true,
      '0': false,
      '65536': false,
      '-5': false,
      '9000.0': false,
      '9 000': false,
      'abc': false,
      '': false,
    };
    for (final MapEntry<String, bool> e in ports.entries) {
      test('port "${e.key}" accepted: ${e.value}', () {
        final Uri? uri =
            buildRobotEndpoint(host: '10.0.0.5', port: e.key, path: '');
        expect(uri != null, e.value);
        if (uri != null) {
          expect(uri.port, int.parse(e.key.trim()));
        }
      });
    }
  });

  group('K2: path normalisation (empty means /)', () {
    const Map<String, String> paths = <String, String>{
      '': 'ws://r.local:81/',
      '   ': 'ws://r.local:81/',
      '/': 'ws://r.local:81/',
      'data': 'ws://r.local:81/data',
      '  data/x  ': 'ws://r.local:81/data/x',
      '/a/b': 'ws://r.local:81/a/b',
    };
    for (final MapEntry<String, String> e in paths.entries) {
      test('path "${e.key}" gives ${e.value}', () {
        expect(
            buildRobotEndpoint(host: ' r.local ', port: '81', path: e.key)
                .toString(),
            e.value);
      });
    }

    test('a built endpoint parses back to itself', () {
      for (final String p in paths.keys) {
        final Uri built =
            buildRobotEndpoint(host: 'r.local', port: '81', path: p)!;
        expect(parseRobotAddress(built.toString()), built, reason: p);
      }
    });
  });

  group('wss endpoint', () {
    test('wss is accepted and kept', () {
      final Uri uri = parseRobotAddress('wss://robot.example:8443/live')!;
      expect(uri.scheme, 'wss');
      expect(uri.port, 8443);
      expect(uri.path, '/live');
    });

    test('wss without a port is rejected (no default)', () {
      expect(parseRobotAddress('wss://robot.example/live'), isNull);
    });

    test('the connector receives the wss endpoint unchanged', () {
      fakeAsync((FakeAsync async) {
        final FakeRobot robot = FakeRobot();
        final MemoryAddressStore store = MemoryAddressStore();
        final RobotLinkController c =
            RobotLinkController(connector: robot.connect, store: store);
        expect(c.connect('wss://robot.example:8443/live'), isTrue);
        async.flushMicrotasks();
        expect(robot.uris.single.toString(), 'wss://robot.example:8443/live');
        expect(store.value, 'wss://robot.example:8443/live');
        c.dispose();
      });
    });
  });
}
