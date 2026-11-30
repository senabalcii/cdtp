import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/domain/link/link_monitor.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_robot.dart';

void main() {
  late FakeRobot robot;
  late MemoryAddressStore store;

  setUp(() {
    robot = FakeRobot();
    store = MemoryAddressStore();
  });

  RobotLinkController make() =>
      RobotLinkController(connector: robot.connect, store: store);

  /// Sends telemetry once per second for [seconds] seconds.
  int stream(FakeAsync async, FakeConnection c, int fromSeq, int seconds) {
    int seq = fromSeq;
    for (int i = 0; i < seconds; i++) {
      c.telemetry(seq++);
      async.elapse(const Duration(seconds: 1));
    }
    return seq;
  }

  test('invalid address is rejected without connecting', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      expect(c.connect(''), isFalse);
      expect(c.errorText, isNotNull);
      expect(c.status, LinkStatus.disconnected);
      async.flushMicrotasks();
      expect(robot.attempts, 0);
      c.dispose();
    });
  });

  test('connects to ws://host:8765/telemetry and becomes Bağlı on telemetry', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      expect(c.connect('192.168.4.1:8765/telemetry'), isTrue);
      expect(c.status, LinkStatus.connecting);
      async.flushMicrotasks();
      expect(robot.uris.single.toString(), 'ws://192.168.4.1:8765/telemetry');
      robot.last
        ..hello()
        ..telemetry(1);
      async.flushMicrotasks();
      expect(c.status, LinkStatus.connected);
      expect(c.hello!.robotId, 'team-07');
      expect(c.lastTelemetry!.batteryPercent, 82);
      c.dispose();
    });
  });

  test('address is remembered', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('10.0.0.5:9000');
      async.flushMicrotasks();
      expect(store.value, 'ws://10.0.0.5:9000/');
      c.dispose();

      final RobotLinkController again = make();
      again.loadSavedAddress();
      async.flushMicrotasks();
      expect(again.addressText, 'ws://10.0.0.5:9000/');
      again.dispose();
    });
  });

  test('silence: Zayıf after 1.5 s, Koptu within 2 s, then reconnects', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      final FakeConnection first = robot.last;
      first.hello();
      stream(async, first, 1, 3); // seq 1..3, last at t=2 s, now t=3 s
      // last telemetry at t=2.0; now t=3.0 → 1.0 s of silence
      expect(c.status, LinkStatus.connected);
      async.elapse(const Duration(milliseconds: 600)); // 1.6 s
      expect(c.status, LinkStatus.weak);
      async.elapse(const Duration(milliseconds: 500)); // 2.1 s
      expect(c.status, LinkStatus.lost);
      // A fresh connection was opened because the robot was silent.
      expect(robot.attempts, 2);
      expect(first.closed, isTrue);
      // The new connection does not hide the dropout.
      async.flushMicrotasks();
      async.elapse(const Duration(milliseconds: 300));
      expect(c.status, LinkStatus.lost);
      expect(robot.attempts, 2);

      // Robot answers on the new connection: back to Bağlı by itself.
      robot.last.telemetry(6);
      async.flushMicrotasks();
      expect(c.status, LinkStatus.connected);
      expect(c.monitor.lostCount, 2); // seq 4 and 5 never arrived
      expect(c.monitor.dropouts, 1);
      c.dispose();
    });
  });

  test('socket closed by robot: reconnects after a short delay', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      robot.last.telemetry(1);
      async.flushMicrotasks();
      robot.last.drop();
      async.flushMicrotasks();
      expect(robot.attempts, 1);
      async.elapse(const Duration(milliseconds: 600));
      expect(robot.attempts, 2);
      robot.last.telemetry(2);
      async.flushMicrotasks();
      expect(c.status, LinkStatus.connected);
      c.dispose();
    });
  });

  test('unreachable robot: error text and retries', () {
    fakeAsync((FakeAsync async) {
      robot.failNext = true;
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      expect(c.errorText, contains('ulaşılamadı'));
      expect(c.status, LinkStatus.connecting);
      async.elapse(const Duration(milliseconds: 600));
      expect(robot.attempts, 2);
      robot.last.telemetry(1);
      async.flushMicrotasks();
      expect(c.status, LinkStatus.connected);
      expect(c.errorText, isNull);
      c.dispose();
    });
  });

  test('only ping messages are ever sent (no motion commands, spec 5.1)', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      stream(async, robot.last, 1, 5);
      final List<Map<String, Object?>> sent = robot.last.sentMessages;
      expect(sent.length, greaterThanOrEqualTo(5));
      for (final Map<String, Object?> m in sent) {
        expect(m.keys.toSet(), <String>{'type', 't_ms'});
        expect(m['type'], 'ping');
      }
      c.dispose();
    });
  });

  test('pong with robot clock synchronises the clocks', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      final FakeConnection conn = robot.last;
      final int sentAt = conn.sentMessages.first['t_ms']! as int;
      async.elapse(const Duration(milliseconds: 40));
      conn.push(<String, Object?>{'type': 'pong', 't_ms': sentAt, 'robot_t_ms': 5000});
      async.flushMicrotasks();
      expect(c.clockSync.isSynced, isTrue);
      expect(c.clockSync.bestRttMs, 40);
      // Robot time 5000 was reached half way through the round trip.
      expect(c.clockSync.robotToAppMs(5000), sentAt + 20);
      c.dispose();
    });
  });

  test('charging event is kept', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      robot.last.push(<String, Object?>{'type': 'event', 'name': 'charging_started', 't_ms': 8000});
      async.flushMicrotasks();
      expect(c.lastEvent!.name, 'charging_started');
      expect(c.lastEvent!.robotTimeMs, 8000);
      c.dispose();
    });
  });

  test('malformed frames are counted and do not keep the link alive', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      robot.last.telemetry(1);
      async.flushMicrotasks();
      for (int i = 0; i < 3; i++) {
        async.elapse(const Duration(milliseconds: 700));
        robot.last.pushRaw('{"type": "telemetry", BROKEN');
        async.flushMicrotasks();
      }
      expect(c.monitor.malformedCount, 3);
      expect(c.status, LinkStatus.lost);
      c.dispose();
    });
  });

  test('rate shown is about 1 Hz', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      stream(async, robot.last, 1, 6);
      expect(c.rateHz, closeTo(1.0, 0.01));
      c.dispose();
    });
  });

  test('disconnect stops everything; no timers left', () {
    fakeAsync((FakeAsync async) {
      final RobotLinkController c = make();
      c.connect('192.168.4.1:8765/telemetry');
      async.flushMicrotasks();
      robot.last.telemetry(1);
      async.flushMicrotasks();
      c.disconnect();
      async.flushMicrotasks();
      expect(c.status, LinkStatus.disconnected);
      expect(c.isActive, isFalse);
      expect(robot.last.closed, isTrue);
      async.elapse(const Duration(seconds: 5));
      expect(robot.attempts, 1);
      expect(async.periodicTimerCount, 0);
      c.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });
}
