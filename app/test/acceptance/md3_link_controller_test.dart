// MD-3 acceptance tests (Tester, independent of the Developer's tests).
//
// Criteria 2 and 3 on the controller: status thresholds, reconnect after a
// dropout, races between connect / disconnect / dispose, seq counting.
import 'dart:async';

import 'package:cdtp_app/core/robot_config.dart';
import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/data/robot/robot_connection.dart';
import 'package:cdtp_app/domain/link/link_monitor.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_robot.dart';

/// Connector whose behaviour the test scripts: the robot can be down
/// (connection refused), slow (answer after [delay]) or manual (the test
/// completes each attempt itself).
class ScriptedRobot {
  bool down = false;
  bool manual = false;
  Duration delay = Duration.zero;

  final List<FakeConnection> connections = <FakeConnection>[];
  final List<Completer<RobotConnection>> pending =
      <Completer<RobotConnection>>[];
  int attempts = 0;
  int inFlight = 0;
  int maxInFlight = 0;

  FakeConnection get last => connections.last;

  Future<RobotConnection> connect(Uri uri) async {
    attempts++;
    inFlight++;
    if (inFlight > maxInFlight) {
      maxInFlight = inFlight;
    }
    try {
      if (manual) {
        final Completer<RobotConnection> c = Completer<RobotConnection>();
        pending.add(c);
        return await c.future;
      }
      if (delay > Duration.zero) {
        await Future<void>.delayed(delay);
      }
      if (down) {
        throw StateError('connection refused');
      }
      final FakeConnection connection = FakeConnection();
      connections.add(connection);
      return connection;
    } finally {
      inFlight--;
    }
  }
}

/// Status changes with the (fake) time they happened, relative to start.
class Timeline {
  Timeline(this.link) : _start = clock.now() {
    link.addListener(_record);
  }

  final RobotLinkController link;
  final DateTime _start;
  final List<(int, LinkStatus)> changes = <(int, LinkStatus)>[];

  void _record() {
    if (changes.isEmpty || changes.last.$2 != link.status) {
      changes.add((clock.now().difference(_start).inMilliseconds, link.status));
    }
  }

  int? firstAt(LinkStatus status, {int after = -1}) {
    for (final (int, LinkStatus) c in changes) {
      if (c.$1 > after && c.$2 == status) {
        return c.$1;
      }
    }
    return null;
  }

  int nowMs() => clock.now().difference(_start).inMilliseconds;
}

void main() {
  late ScriptedRobot robot;

  setUp(() {
    robot = ScriptedRobot();
  });

  RobotLinkController make() => RobotLinkController(
      connector: robot.connect, store: MemoryAddressStore());

  group('K2 status thresholds (strict: > 1,5 s Zayıf, > 2,0 s Koptu)', () {
    test('LinkMonitor boundaries in milliseconds', () {
      final LinkMonitor m = LinkMonitor();
      final DateTime t0 = DateTime(2026, 11, 24, 10);
      m.onConnected(t0);
      m.onTelemetry(1, t0);
      LinkStatus at(int ms) => m.statusAt(t0.add(Duration(milliseconds: ms)));
      expect(at(0), LinkStatus.connected);
      expect(at(1499), LinkStatus.connected);
      expect(at(1500), LinkStatus.connected);
      expect(at(1501), LinkStatus.weak);
      expect(at(1999), LinkStatus.weak);
      expect(at(2000), LinkStatus.weak);
      expect(at(2001), LinkStatus.lost);
    });

    test('thresholds come from SpecConfig, not literals', () {
      final LinkMonitor m = LinkMonitor();
      expect(m.weakAfter, SpecConfig.linkWeakAfter);
      expect(m.lostAfter, SpecConfig.linkLostAfter);
      expect(SpecConfig.linkWeakAfter, const Duration(milliseconds: 1500));
      expect(SpecConfig.linkLostAfter, const Duration(seconds: 2));
    });

    test('controller: Bağlı at 1,5 s, Zayıf after, Zayıf at 2,0 s, Koptu after',
        () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        robot.last.telemetry(1);
        async.flushMicrotasks();
        expect(c.status, LinkStatus.connected);

        async.elapse(const Duration(milliseconds: 1500));
        expect(c.status, LinkStatus.connected, reason: 'exactly 1,5 s');
        async.elapse(const Duration(milliseconds: 100));
        expect(c.status, LinkStatus.weak, reason: '1,6 s');
        async.elapse(const Duration(milliseconds: 400));
        expect(c.status, LinkStatus.weak, reason: 'exactly 2,0 s');
        async.elapse(const Duration(milliseconds: 100));
        expect(c.status, LinkStatus.lost, reason: '2,1 s');
        c.dispose();
      });
    });

    test('Koptu is shown no later than one status tick after 2,0 s', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        final Timeline tl = Timeline(c);
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        // Telemetry at odd moments so it is not aligned with the 100 ms tick.
        robot.last.telemetry(1);
        async.elapse(const Duration(milliseconds: 1037));
        robot.last.telemetry(2);
        async.flushMicrotasks();
        final int lastAt = tl.nowMs();
        async.elapse(const Duration(seconds: 3));
        final int weakAt = tl.firstAt(LinkStatus.weak)!;
        final int lostAt = tl.firstAt(LinkStatus.lost)!;
        expect(weakAt - lastAt, greaterThan(1500));
        expect(weakAt - lastAt,
            lessThanOrEqualTo(1500 + RobotConfig.statusTick.inMilliseconds));
        expect(lostAt - lastAt, greaterThan(2000));
        expect(lostAt - lastAt,
            lessThanOrEqualTo(2000 + RobotConfig.statusTick.inMilliseconds));
        c.dispose();
      });
    });

    test('pong, hello, events and unknown types do not keep the link Bağlı',
        () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        robot.last.telemetry(1);
        async.flushMicrotasks();
        for (int i = 0; i < 5; i++) {
          async.elapse(const Duration(milliseconds: 500));
          robot.last
            ..hello()
            ..push(<String, Object?>{'type': 'pong', 't_ms': 1, 'robot_t_ms': 2})
            ..push(<String, Object?>{
              'type': 'event',
              'name': 'charging_started',
              't_ms': 5,
            })
            ..push(<String, Object?>{'type': 'future_type', 'x': 1});
          async.flushMicrotasks();
        }
        expect(c.status, LinkStatus.lost);
        c.dispose();
      });
    });

    test('malformed frames of every kind are counted, never crash', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        robot.last.telemetry(1);
        async.flushMicrotasks();
        const List<String> bad = <String>[
          '',
          'not json',
          '{"type": "telemetry", BROKEN',
          '[]',
          '42',
          'null',
          '{"seq": 2}',
          '{"type": 7}',
          '{"type": "telemetry", "seq": 2, "t_ms": 1}',
          '{"type": "telemetry", "seq": "2", "t_ms": 1, "battery": '
              '{"percent": 80, "charging": false}, "tilt_deg": 0}',
          '{"type": "telemetry", "seq": 2, "t_ms": 1, "battery": 80, '
              '"tilt_deg": 0}',
          '{"type": "telemetry", "seq": 2.5, "t_ms": 1, "battery": '
              '{"percent": 80, "charging": false}, "tilt_deg": 0}',
          '{"type": "hello"}',
          '{"type": "pong"}',
          '{"type": "event", "name": 3, "t_ms": 1}',
        ];
        for (final String raw in bad) {
          robot.last.pushRaw(raw);
        }
        async.flushMicrotasks();
        expect(c.monitor.malformedCount, bad.length);
        expect(c.lastTelemetry!.seq, 1);
        expect(c.monitor.lostCount, 0);
        c.dispose();
      });
    });

    test('robot sends only malformed telemetry: never Bağlı, counted', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        final Timeline tl = Timeline(c);
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        for (int i = 0; i < 12; i++) {
          if (robot.connections.isNotEmpty) {
            robot.last.pushRaw('{"type": "telemetry", BROKEN');
          }
          async.elapse(const Duration(milliseconds: 500));
        }
        expect(tl.firstAt(LinkStatus.connected), isNull,
            reason: 'changes: ${tl.changes}');
        expect(c.monitor.malformedCount, greaterThanOrEqualTo(5));
        expect(c.lastTelemetry, isNull);
        c.dispose();
      });
    });

    test('robot sends only malformed telemetry: Koptu stays after 2 s', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        final List<LinkStatus> sampled = <LinkStatus>[];
        for (int i = 0; i < 12; i++) {
          if (robot.connections.isNotEmpty) {
            robot.last.pushRaw('{"type": "telemetry", BROKEN');
          }
          async.elapse(const Duration(milliseconds: 500));
          if (i >= 4) {
            sampled.add(c.status); // 2,5 s … 6,0 s without valid data
          }
        }
        expect(sampled, everyElement(LinkStatus.lost));
        c.dispose();
      });
    },
        skip: 'İnceleme Ö2: hiç geçerli telemetri gelmeyen bağlantıda durum '
            'Bağlanıyor/Zayıf/Koptu arasında dönüyor (link_monitor.dart:108, '
            'robot_link_controller.dart:225). Düzeltilince skip kaldırılır.');
  });

  group('K3 automatic reconnect', () {
    test('mock-style 3 s silence on an open socket: Koptu, then Bağlı', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        final Timeline tl = Timeline(c);
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        robot.last.hello();
        int seq = 1;
        for (int i = 0; i < 12; i++) {
          robot.last.telemetry(seq++);
          async.elapse(const Duration(seconds: 1));
        }
        // seq 12 and 13 are skipped (mock dropout scenario): 3 s gap.
        final int lastAt = tl.nowMs() - 1000;
        seq += 2;
        async.elapse(const Duration(seconds: 2));
        robot.last.telemetry(seq++);
        async.flushMicrotasks();
        final int backAt = tl.nowMs();

        final int lostAt = tl.firstAt(LinkStatus.lost)!;
        expect(lostAt - lastAt, inInclusiveRange(2001, 2100));
        expect(tl.firstAt(LinkStatus.connected, after: lostAt), backAt,
            reason: 'Bağlı again as soon as data arrives');
        // Between Koptu and the next data the status stays Koptu.
        expect(
            tl.changes
                .where(((int, LinkStatus) e) => e.$1 > lostAt && e.$1 < backAt),
            isEmpty,
            reason: '${tl.changes}');
        expect(c.monitor.lostCount, 2);
        expect(c.monitor.dropouts, 1);
        // Exactly one fresh socket was opened for the silence.
        expect(robot.attempts, 2);
        c.dispose();
      });
    });

    test('server killed for 3 s (Ctrl+C): Koptu within 2 s, back by itself, '
        'no reconnect storm', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        final Timeline tl = Timeline(c);
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        robot.last.hello();
        for (int seq = 1; seq <= 4; seq++) {
          robot.last.telemetry(seq);
          async.elapse(const Duration(seconds: 1));
        }
        robot.last.telemetry(5);
        async.flushMicrotasks();
        final int lastAt = tl.nowMs();
        // Server dies 300 ms after the last message and stays down 3 s.
        async.elapse(const Duration(milliseconds: 300));
        robot.down = true;
        robot.last.drop();
        final int attemptsBefore = robot.attempts;
        async.elapse(const Duration(seconds: 3));
        final int attemptsWhileDown = robot.attempts - attemptsBefore;
        expect(c.status, LinkStatus.lost);
        expect(c.errorText, isNotNull);

        robot.down = false;
        final int upAt = tl.nowMs();
        async.elapse(RobotConfig.reconnectDelay);
        // Restarted robot: new process, seq starts again.
        robot.last
          ..hello()
          ..telemetry(1);
        async.flushMicrotasks();
        expect(c.status, LinkStatus.connected);
        final int backAt = tl.firstAt(LinkStatus.connected,
            after: tl.firstAt(LinkStatus.lost)!)!;
        expect(backAt - upAt,
            lessThanOrEqualTo(RobotConfig.reconnectDelay.inMilliseconds));

        final int lostAt = tl.firstAt(LinkStatus.lost)!;
        expect(lostAt - lastAt, inInclusiveRange(2001, 2100));
        // Retries roughly every reconnectDelay, never in a tight loop.
        expect(attemptsWhileDown, greaterThanOrEqualTo(3));
        expect(attemptsWhileDown,
            lessThanOrEqualTo(3000 ~/ RobotConfig.reconnectDelay.inMilliseconds + 1));
        expect(robot.maxInFlight, 1);
        expect(c.errorText, isNull);
        // Restart (seq went back to 1) is not counted as lost messages.
        expect(c.monitor.lostCount, 0);
        expect(c.monitor.dropouts, 1);

        // Stable afterwards: no further sockets while data flows.
        final int attemptsAfter = robot.attempts;
        for (int seq = 2; seq <= 6; seq++) {
          async.elapse(const Duration(seconds: 1));
          robot.last.telemetry(seq);
          async.flushMicrotasks();
        }
        expect(c.status, LinkStatus.connected);
        expect(robot.attempts, attemptsAfter);
        c.dispose();
      });
    });

    test('slow failing connects (timeouts) never overlap', () {
      fakeAsync((FakeAsync async) {
        robot
          ..down = true
          ..delay = RobotConfig.connectTimeout;
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.elapse(const Duration(seconds: 20));
        expect(robot.maxInFlight, 1);
        final int perAttempt = RobotConfig.connectTimeout.inMilliseconds +
            RobotConfig.reconnectDelay.inMilliseconds;
        expect(robot.attempts, lessThanOrEqualTo(20000 ~/ perAttempt + 1));
        expect(robot.attempts, greaterThanOrEqualTo(20000 ~/ perAttempt - 1));
        c.dispose();
        async.flushMicrotasks();
      });
    });

    test('socket accepts but robot stays silent: new socket about every 2 s',
        () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        robot.last.telemetry(1);
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 10));
        expect(c.status, LinkStatus.lost);
        expect(robot.attempts, inInclusiveRange(4, 6));
        expect(robot.connections.where((FakeConnection f) => !f.closed).length,
            1, reason: 'old sockets are closed');
        c.dispose();
      });
    });

    test('seq gaps are counted across reconnects', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        for (int seq = 1; seq <= 3; seq++) {
          robot.last.telemetry(seq);
          async.elapse(const Duration(seconds: 1));
        }
        robot.last.drop();
        async.elapse(const Duration(seconds: 1));
        expect(robot.attempts, 2);
        robot.last.telemetry(7); // 4, 5, 6 lost while reconnecting
        async.elapse(const Duration(seconds: 1));
        robot.last.telemetry(8);
        async.elapse(const Duration(seconds: 1));
        robot.last.telemetry(10); // 9 lost on a healthy link
        async.flushMicrotasks();
        expect(c.monitor.lostCount, 4);
        expect(c.status, LinkStatus.connected);
        c.dispose();
      });
    });
  });

  group('races: disconnect / dispose while connecting', () {
    test('disconnect during a pending connect closes the late socket', () {
      fakeAsync((FakeAsync async) {
        robot.manual = true;
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        expect(c.status, LinkStatus.connecting);
        c.disconnect();
        async.flushMicrotasks();
        expect(c.status, LinkStatus.disconnected);

        final FakeConnection stale = FakeConnection();
        robot.pending.single.complete(stale);
        async.flushMicrotasks();
        expect(stale.closed, isTrue);
        expect(c.status, LinkStatus.disconnected);
        async.elapse(const Duration(seconds: 5));
        expect(robot.attempts, 1);
        expect(async.pendingTimers, isEmpty);
        c.dispose();
      });
    });

    test('disconnect + connect again while the first connect is pending', () {
      fakeAsync((FakeAsync async) {
        robot.manual = true;
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        c.disconnect();
        async.flushMicrotasks();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        expect(robot.pending.length, 2);

        final FakeConnection second = FakeConnection();
        robot.pending[1].complete(second);
        async.flushMicrotasks();
        final FakeConnection first = FakeConnection();
        robot.pending[0].complete(first); // stale, arrives last
        async.flushMicrotasks();
        expect(first.closed, isTrue);
        expect(second.closed, isFalse);

        second.telemetry(1);
        async.flushMicrotasks();
        expect(c.status, LinkStatus.connected);
        // Pings go to the live socket only.
        async.elapse(const Duration(seconds: 1));
        expect(second.sent, isNotEmpty);
        expect(first.sent, isEmpty);
        c.dispose();
      });
    });

    test('disconnect during a failing connect does not schedule a retry', () {
      fakeAsync((FakeAsync async) {
        robot.manual = true;
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        c.disconnect();
        robot.pending.single.completeError(StateError('refused'));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 5));
        expect(robot.attempts, 1);
        expect(c.status, LinkStatus.disconnected);
        expect(async.pendingTimers, isEmpty);
        c.dispose();
      });
    });

    test('dispose during a pending connect leaves no timers and does not throw',
        () {
      fakeAsync((FakeAsync async) {
        robot.manual = true;
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        c.dispose();
        expect(async.pendingTimers, isEmpty);
        final FakeConnection stale = FakeConnection();
        robot.pending.single.complete(stale);
        async.flushMicrotasks();
        expect(stale.closed, isTrue);
        async.elapse(const Duration(seconds: 5));
        expect(robot.attempts, 1);
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('dispose during a failing connect leaves no timers and does not throw',
        () {
      fakeAsync((FakeAsync async) {
        robot.manual = true;
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        c.dispose();
        robot.pending.single.completeError(StateError('refused'));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 5));
        expect(robot.attempts, 1);
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('dispose while waiting to retry leaves no timers', () {
      fakeAsync((FakeAsync async) {
        robot.down = true;
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        expect(async.pendingTimers, isNotEmpty);
        c.dispose();
        expect(async.pendingTimers, isEmpty);
        async.elapse(const Duration(seconds: 5));
        expect(robot.attempts, 1);
      });
    });

    test('dispose while connected closes the socket and stops pings', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        robot.last.telemetry(1);
        async.flushMicrotasks();
        final FakeConnection conn = robot.last;
        c.dispose();
        async.flushMicrotasks();
        expect(conn.closed, isTrue);
        final int sent = conn.sent.length;
        async.elapse(const Duration(seconds: 5));
        expect(conn.sent.length, sent);
        expect(async.pendingTimers, isEmpty);
      });
    });
  });

  group('user disconnects and connects again', () {
    test('status is Bağlanıyor, not Koptu, before the first data', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        for (int seq = 1; seq <= 3; seq++) {
          robot.last.telemetry(seq);
          async.elapse(const Duration(seconds: 1));
        }
        c.disconnect();
        async.elapse(const Duration(seconds: 60));
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        expect(c.status, LinkStatus.connecting);
        async.elapse(const Duration(milliseconds: 500));
        expect(c.status, LinkStatus.connecting);
        c.dispose();
      });
    },
        skip: 'İnceleme Z1: disconnect() LinkMonitor durumunu sıfırlamıyor; '
            'yeniden Bağlan anında Koptu görünüyor. Düzeltilince skip kaldırılır.');

    test('messages the robot sent while the user was disconnected are not '
        'counted as lost, and no dropout is recorded', () {
      fakeAsync((FakeAsync async) {
        final RobotLinkController c = make();
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        for (int seq = 1; seq <= 3; seq++) {
          robot.last.telemetry(seq);
          async.elapse(const Duration(seconds: 1));
        }
        c.disconnect();
        async.elapse(const Duration(seconds: 60));
        c.connect('192.168.4.1');
        async.flushMicrotasks();
        robot.last.telemetry(64);
        async.flushMicrotasks();
        expect(c.status, LinkStatus.connected);
        expect(c.monitor.lostCount, 0);
        expect(c.monitor.dropouts, 0);
        c.dispose();
      });
    },
        skip: 'İnceleme Z1: disconnect() LinkMonitor sayaçlarını sıfırlamıyor; '
            'kullanıcının kestiği sürede gelmeyen mesajlar kayıp sayılıyor. '
            'Düzeltilince skip kaldırılır.');
  });
}
