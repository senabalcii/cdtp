// MD-17 acceptance (Tester): the message format lives in one adapter
// (RobotProtocol). A custom adapter injected into RobotLinkController is used
// for every decode and every ping, and nothing else depends on the format.
import 'dart:io';

import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/data/robot/robot_messages.dart';
import 'package:cdtp_app/data/robot/robot_protocol.dart';
import 'package:cdtp_app/domain/link/link_monitor.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_robot.dart';

/// A made-up, non-JSON wire format: `H|id|fw`, `T|seq|percent|charging|tilt`,
/// `P|echo|robot`.
class PipeProtocol implements RobotProtocol {
  final List<String> decoded = <String>[];
  final List<int> pings = <int>[];

  @override
  RobotMessage decode(String frame) {
    decoded.add(frame);
    final List<String> p = frame.split('|');
    try {
      switch (p.first) {
        case 'H':
          return HelloMessage(robotId: p[1], firmware: p[2], protocol: 'pipe');
        case 'T':
          return TelemetryMessage(
            seq: int.parse(p[1]),
            robotTimeMs: 0,
            batteryPercent: int.parse(p[2]),
            charging: p[3] == '1',
            tiltDeg: double.parse(p[4]),
          );
        case 'P':
          return PongMessage(
              echoMs: int.parse(p[1]), robotTimeMs: int.parse(p[2]));
      }
    } on Object {
      throw const ProtocolException('bad pipe frame');
    }
    throw const ProtocolException('unknown pipe frame');
  }

  @override
  String encodePing(int appTimeMs) {
    pings.add(appTimeMs);
    return 'PING|$appTimeMs';
  }

  @override
  void reset() {}
}

void main() {
  late FakeRobot robot;
  late PipeProtocol protocol;

  setUp(() {
    robot = FakeRobot();
    protocol = PipeProtocol();
  });

  RobotLinkController make() => RobotLinkController(
        connector: robot.connect,
        store: MemoryAddressStore(),
        protocol: protocol,
      );

  test('injected adapter decodes frames into the app state', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('ble://robot?id=ROBOT-5');
      async.flushMicrotasks();
      robot.last
        ..pushRaw('H|pipe-bot|fw-9')
        ..pushRaw('T|1|55|1|2.5');
      async.flushMicrotasks();
      expect(protocol.decoded, <String>['H|pipe-bot|fw-9', 'T|1|55|1|2.5']);
      expect(c.hello!.robotId, 'pipe-bot');
      expect(c.hello!.firmware, 'fw-9');
      expect(c.lastTelemetry!.batteryPercent, 55);
      expect(c.lastTelemetry!.charging, isTrue);
      expect(c.lastTelemetry!.tiltDeg, 2.5);
      expect(c.status, LinkStatus.connected);
      c.dispose();
    });
  });

  test('frames of the default JSON format are malformed for this adapter', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('ble://robot?id=ROBOT-5');
      async.flushMicrotasks();
      robot.last.telemetry(1); // JSON frame
      async.flushMicrotasks();
      expect(c.monitor.malformedCount, 1);
      expect(c.lastTelemetry, isNull);
      c.dispose();
    });
  });

  test('every outgoing frame is the adapter ping, once per second', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('ble://robot?id=ROBOT-5');
      async.flushMicrotasks();
      int seq = 1;
      for (int i = 0; i < 3; i++) {
        robot.last.pushRaw('T|${seq++}|80|0|0.0');
        async.elapse(const Duration(seconds: 1));
      }
      final List<String> sent = robot.last.sent;
      expect(sent.length, greaterThanOrEqualTo(3));
      expect(sent.length, protocol.pings.length);
      for (final String frame in sent) {
        expect(frame, startsWith('PING|'));
      }
      c.dispose();
    });
  });

  test('pong decoded by the adapter feeds the clock sync', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('ble://robot?id=ROBOT-5');
      async.flushMicrotasks();
      final int sentAt = protocol.pings.first;
      async.elapse(const Duration(milliseconds: 40));
      robot.last.pushRaw('P|$sentAt|5000');
      async.flushMicrotasks();
      expect(c.clockSync.isSynced, isTrue);
      expect(c.clockSync.bestRttMs, 40);
      c.dispose();
    });
  });

  test('default controller uses the placeholder JSON adapter', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c =
          RobotLinkController(connector: robot.connect, store: MemoryAddressStore());
      c.connect('ble://robot?id=ROBOT-5');
      async.flushMicrotasks();
      robot.last.telemetry(1);
      async.flushMicrotasks();
      expect(c.lastTelemetry!.seq, 1);
      expect(robot.last.sentMessages.first['type'], 'ping');
      c.dispose();
    });
  });

  test('source guard: wire format only in robot_protocol / robot_messages', () {
    const Set<String> adapter = <String>{
      'lib/data/robot/robot_protocol.dart',
      'lib/data/robot/robot_messages.dart',
      // The sealed test record is JSON by design (ADR-004, MD-11); it is
      // not a robot wire format.
      'lib/data/record/record_codec.dart',
      // The demo robot plays the mock robot's placeholder format inside the
      // app (ADR-015); the app itself still reads it only through the
      // adapter.
      'lib/demo/demo_robot.dart',
    };
    final Map<String, String> source = <String, String>{
      for (final File f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((File f) => f.path.endsWith('.dart')))
        f.path.replaceAll(r'\', '/'): f.readAsStringSync(),
    };
    expect(source.keys, containsAll(adapter));
    final List<String> offending = <String>[
      for (final MapEntry<String, String> e in source.entries)
        if (!adapter.contains(e.key))
          for (final String needle in <String>[
            'dart:convert',
            'jsonDecode',
            'jsonEncode',
            'parseRobotMessage',
            "'type'",
            "'t_ms'",
          ])
            if (e.value.contains(needle)) '${e.key}: $needle',
    ];
    expect(offending, isEmpty);
  });
}
