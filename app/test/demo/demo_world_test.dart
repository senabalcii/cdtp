// Demo mode (ADR-015): each scripted run gives the intended result when it
// goes through the real tracker, auto-end rule and evaluation.
import 'dart:async';

import 'package:cdtp_app/data/robot/robot_messages.dart';
import 'package:cdtp_app/data/robot/robot_protocol.dart';
import 'package:cdtp_app/demo/demo_robot.dart';
import 'package:cdtp_app/demo/demo_world.dart';
import 'package:cdtp_app/domain/evaluation/auto_end.dart';
import 'package:cdtp_app/domain/evaluation/eval_input.dart';
import 'package:cdtp_app/domain/evaluation/eval_result.dart';
import 'package:cdtp_app/domain/evaluation/evaluator.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart' hide Evaluation;

typedef DemoRun = ({Evaluation evaluation, AutoEndReason? ended, double endS});

DemoRun runDemo(TaskKind task,
    {ExpectedDirection? direction, bool fail = false}) {
  final MotionTracker tracker = MotionTracker();
  final List<TelemetrySample> telemetry = <TelemetrySample>[];
  final List<Duration> charges = <Duration>[];
  bool charging = false;
  EvalInput input(Duration end) => EvalInput(
        task: task,
        direction: direction,
        end: end,
        camera: <CamSample>[
          for (final TrackSample s in tracker.samples)
            CamSample(
              s.t,
              position: s.robotVisible ? s.position : null,
              headingDeg: s.headingDeg,
              heightM: s.height,
              boxSeen: s.boxOffsetM != null,
            ),
        ],
        telemetry: List<TelemetrySample>.of(telemetry),
        chargeStarts: List<Duration>.of(charges),
        boxFallenAt: <TrackEvent>[
          for (final TrackEvent e in tracker.events)
            if (e.kind == TrackEventKind.boxFallen) e,
        ].firstOrNull?.t,
        station: tracker.floor?.toFloor(DemoWorld.dock),
      );

  AutoEndReason? ended;
  Duration end = Duration.zero;
  // 15 fps for up to 65 s; telemetry every second from 0,5 s.
  for (int k = 0; k <= 65 * 15; k++) {
    final Duration t = Duration(microseconds: (k * 1e6 / 15).round());
    final double s = t.inMicroseconds / 1e6;
    final DemoScene scene = DemoWorld.scene(task, direction, fail, s);
    if (scene.charging && !charging) {
      charges.add(t);
    }
    charging = scene.charging;
    tracker.add(t, scene.observation());
    if (k % 15 == 7) {
      telemetry.add(TelemetrySample(t,
          tiltDeg: scene.tiltDeg,
          charging: scene.charging,
          fallenState: scene.state == RobotNames.fallenState));
    }
    end = t;
    if (k % 8 == 0) {
      ended = checkAutoEnd(input(t));
      if (ended != null) {
        break;
      }
    }
  }
  tracker.finish(end);
  return (
    evaluation: evaluateTest(input(end)),
    ended: ended,
    endS: end.inMilliseconds / 1000,
  );
}

void main() {
  group('scripted runs', () {
    for (final TaskKind task in TaskKind.values) {
      final ExpectedDirection? dir =
          task.needsDirection ? ExpectedDirection.forward : null;
      test('${task.name} passing run passes and ends by itself', () {
        final DemoRun r = runDemo(task, direction: dir);
        expect(r.evaluation.reasons, isEmpty);
        expect(r.evaluation.passed, isTrue);
        expect(r.ended, AutoEndReason.completed);
      });
      test('${task.name} failing run fails', () {
        final DemoRun r = runDemo(task, direction: dir, fail: true);
        expect(r.evaluation.passed, isFalse);
        expect(r.evaluation.reasons, isNotEmpty);
      });
    }

    test('G2 backward passes too', () {
      final DemoRun r = runDemo(TaskKind.guidance,
          direction: ExpectedDirection.backward);
      expect(r.evaluation.passed, isTrue);
    });
  });

  test('world follows the test lifecycle', () {
    DateTime now = DateTime(2026, 12, 4, 23);
    final DemoWorld w = DemoWorld(now: () => now);
    expect(w.sceneNow().robot, DemoWorld.dock);
    w.failNext = false;
    w.beginTest(TaskKind.charging, null);
    expect(w.sceneNow().robot.z, lessThan(DemoWorld.dock.z - 0.5));
    now = now.add(const Duration(seconds: 7));
    expect(w.sceneNow().charging, isTrue);
    w.endTest();
    expect(w.sceneNow().charging, isFalse);
  });

  test('demo robot speaks the adapter format, events before telemetry', () {
    fakeAsync((FakeAsync async) {
      DateTime now = DateTime(2026, 12, 4, 23);
      final DemoWorld w = DemoWorld(now: () => now);
      final DemoRobotConnection c = DemoRobotConnection(w);
      final List<RobotMessage> got = <RobotMessage>[];
      const JsonRobotProtocol p = JsonRobotProtocol();
      final StreamSubscription<String> sub =
          c.incoming.listen((String f) => got.add(p.decode(f)));
      w.beginTest(TaskKind.charging, null);
      for (int i = 0; i < 100; i++) {
        now = now.add(const Duration(milliseconds: 100));
        async.elapse(const Duration(milliseconds: 100));
      }
      c.sendText(p.encodePing(1234));
      async.flushMicrotasks();
      expect(got.first, isA<HelloMessage>());
      final List<TelemetryMessage> tel = got.whereType<TelemetryMessage>().toList();
      expect(tel.length, greaterThanOrEqualTo(10));
      expect(tel.last.charging, isTrue);
      final int eventAt = got.indexWhere((RobotMessage m) =>
          m is RobotEventMessage && m.name == RobotNames.chargingStarted);
      final int firstCharging =
          got.indexWhere((RobotMessage m) => m is TelemetryMessage && m.charging == true);
      expect(eventAt, isNonNegative);
      expect(eventAt, lessThan(firstCharging));
      expect(got.last, isA<PongMessage>());
      expect((got.last as PongMessage).echoMs, 1234);
      unawaited(sub.cancel());
      unawaited(c.close());
    });
  });
}
