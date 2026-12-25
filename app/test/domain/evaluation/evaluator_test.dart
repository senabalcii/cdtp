// Scenarios from docs/test-plans/task-criteria-scenarios.md (MD-10).
import 'dart:math' as math;

import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/domain/evaluation/eval_input.dart';
import 'package:cdtp_app/domain/evaluation/eval_result.dart';
import 'package:cdtp_app/domain/evaluation/evaluator.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:flutter_test/flutter_test.dart' hide Evaluation;

import 'eval_scene.dart';

CriterionResult row(Evaluation e, String id) =>
    e.criteria.firstWhere((CriterionResult r) => r.id == id);

Point2 origin(double t) => const Point2(0, 0);

Evaluation g1({
  double end = 32,
  double Function(double t)? tilt,
  bool Function(double t)? fallen,
  bool Function(double t)? skip,
  Point2? Function(double t)? pos,
  double Function(double t)? height,
  double Function(double t)? camTilt,
  Duration? boxFallenAt,
}) =>
    evaluateTest(EvalInput(
      task: TaskKind.staticBalance,
      end: sec(end),
      camera: camera(end, pos ?? origin, height: height, tilt: camTilt),
      telemetry: telemetry(end, tilt: tilt, fallen: fallen, skip: skip),
      boxFallenAt: boxFallenAt,
    ));

void main() {
  group('G1 Statik Denge', () {
    test('G1-1 typical: no fall, 32 s → passed', () {
      final Evaluation e = g1();
      expect(e.passed, isTrue);
      expect(row(e, 'G1.balance').status, EvalStatus.met);
    });

    test('G1-2/3 fall at 29,9 s fails, at 30,0 s passes', () {
      expect(g1(tilt: (double t) => t >= 29.5 ? 60 : 0).passed, isFalse);
      // Telemetry at x,5 s: a fall seen at 30,5 s is after 30,0 s.
      expect(g1(tilt: (double t) => t >= 30.5 ? 60 : 0).passed, isTrue);
    });

    test('G1-4 fall in the 30–32 s extension is information only', () {
      final Evaluation e = g1(tilt: (double t) => t >= 31 ? 60 : 0);
      expect(e.passed, isTrue);
      expect(row(e, 'G1.late').status, EvalStatus.info);
    });

    test('G1-5 ended by hand at 25 s fails', () {
      final Evaluation e = g1(end: 25);
      expect(e.passed, isFalse);
      expect(row(e, 'G1.balance').measured, '25,0 s');
    });

    test('T10-1 tilt 44,9° is no fall, 45,0° and −45,0° are', () {
      expect(g1(tilt: (double t) => t > 10 ? 44.9 : 0).passed, isTrue);
      expect(g1(tilt: (double t) => t > 10 ? 45.0 : 0).passed, isFalse);
      expect(g1(tilt: (double t) => t > 10 ? -45.0 : 0).passed, isFalse);
    });

    test('T10-2 fall state with small tilt is a fall', () {
      expect(g1(fallen: (double t) => t > 10).passed, isFalse);
    });

    test('O4-5 telemetry gap covered by the camera: passed', () {
      final Evaluation e = g1(skip: (double t) => t > 14 && t < 19);
      expect(e.passed, isTrue);
    });

    test('O4-5 camera fallback sees a fall in the gap', () {
      final Evaluation e = g1(
        skip: (double t) => t > 14 && t < 19,
        height: (double t) => t >= 16 ? -0.2 : 0,
      );
      expect(e.passed, isFalse);
      expect(row(e, 'G1.balance').source, EvalSource.camera);
    });

    test('camera tilt ≥ 45° fails even while telemetry sends tilt', () {
      final Evaluation e = g1(camTilt: (double t) => t >= 12 ? 70 : 0);
      expect(e.passed, isFalse);
      expect(row(e, 'G1.balance').source, EvalSource.camera);
      expect(row(e, 'G1.balance').measured, '12,0 s');
    });

    test('robot tilts ≥ 45° and its marker disappears: fall', () {
      final Evaluation e = g1(
        camTilt: (double t) => t >= 12 ? 50 : 0,
        pos: (double t) => t > 12 ? null : const Point2(0, 0),
      );
      expect(e.passed, isFalse);
      expect(row(e, 'G1.balance').source, EvalSource.camera);
    });

    test('one noisy camera frame at 50° is no fall', () {
      final Evaluation e =
          g1(camTilt: (double t) => (t - 12).abs() < 0.01 ? 50 : 0);
      expect(e.passed, isTrue);
    });

    test('marker drops ≥ 0,15 m while telemetry has no tilt (NA): fall', () {
      final Evaluation e = evaluateTest(EvalInput(
        task: TaskKind.staticBalance,
        end: sec(32),
        camera: camera(32, origin, height: (double t) => t >= 9 ? -0.2 : 0),
        telemetry: <TelemetrySample>[
          for (final TelemetrySample s in telemetry(32))
            TelemetrySample(s.receivedAt, tiltDeg: null, charging: null),
        ],
      ));
      expect(e.passed, isFalse);
      expect(robotFallAt(EvalInput(
        task: TaskKind.staticBalance,
        end: sec(32),
        camera: camera(32, origin, height: (double t) => t >= 9 ? -0.2 : 0),
        telemetry: const <TelemetrySample>[],
      )), sec(9));
    });

    test('telemetry gap without camera: unmeasurable → failed', () {
      final Evaluation e = g1(
        skip: (double t) => t > 14 && t < 19,
        pos: (double t) => t > 14 && t < 19 ? null : const Point2(0, 0),
      );
      expect(row(e, 'G1.balance').status, EvalStatus.unmeasurable);
      expect(e.passed, isFalse);
      expect(e.reasons.first, startsWith('ölçülemedi'));
    });

    test('G1-9 box fell: failed by O2', () {
      final Evaluation e = g1(boxFallenAt: sec(20));
      expect(e.passed, isFalse);
      expect(row(e, 'O2').status, EvalStatus.failed);
      expect(e.criteria.first.id, 'O2', reason: 'failed row on top');
    });
  });

  group('G2 Robot Yönlendirmesi', () {
    Evaluation g2(
      Point2? Function(double t) pos, {
      double end = 12,
      ExpectedDirection dir = ExpectedDirection.forward,
    }) =>
        evaluateTest(EvalInput(
          task: TaskKind.guidance,
          direction: dir,
          end: sec(end),
          camera: camera(end, pos),
          telemetry: telemetry(end),
        ));

    test('G2-1 typical 1,00 m then 3 s still: passed, ends at stop + 3 s',
        () {
      final Evaluation e = g2(moveTo(1.0));
      expect(e.passed, isTrue, reason: e.reasons.join(', '));
      expect(e.evaluatedUntil, sec(6.0));
      expect(row(e, 'G2.distance').measured, '1,00 m');
    });

    for (final (double d, bool ok) in <(double, bool)>[
      (0.79, false),
      (0.80, true),
      (1.20, true),
      (1.21, false),
    ]) {
      test('G2-2 distance $d m → ${ok ? 'passed' : 'failed'}', () {
        expect(g2(moveTo(d), end: 15).passed, ok);
      });
    }

    test('G2-4 wrong direction fails; Geri mirrors', () {
      final Point2 Function(double) back =
          moveTo(1.0, dir: const Point2(-1, 0));
      expect(g2(back).passed, isFalse);
      expect(row(g2(back), 'G2.direction').status, EvalStatus.failed);
      expect(g2(back, dir: ExpectedDirection.backward).passed, isTrue);
    });

    test('G2-5 Euclidean distance (0,78 forward, 0,20 sideways)', () {
      final double len = math.sqrt(0.78 * 0.78 + 0.2 * 0.2);
      final Evaluation e =
          g2(moveTo(len, dir: Point2(0.78 / len, 0.2 / len)), end: 15);
      expect(e.passed, isTrue, reason: e.reasons.join(', '));
      expect(row(e, 'G2.distance').measured, '0,81 m');
    });

    test('G2-7 stop 2,9 s then finish fails; 3,0 s passes', () {
      expect(g2(moveTo(1.0), end: 5.9).passed, isFalse);
      expect(row(g2(moveTo(1.0), end: 5.9), 'G2.stop').measured, '2,9 s');
      expect(g2(moveTo(1.0), end: 6.0).passed, isTrue);
    });

    test('G2-9 intermediate stop (0,5 m) does not end the test', () {
      Point2 pos(double t) {
        if (t < 2) {
          return const Point2(0, 0);
        }
        if (t < 2.5) {
          return Point2(t - 2, 0);
        }
        if (t < 6) {
          return const Point2(0.5, 0);
        }
        if (t < 6.5) {
          return Point2(0.5 + t - 6, 0);
        }
        return const Point2(1.0, 0);
      }

      final Evaluation e = g2(pos, end: 14);
      expect(e.passed, isTrue, reason: e.reasons.join(', '));
      expect(e.evaluatedUntil, sec(9.5));
    });

    test('G2-11 no movement for 60 s: timeout', () {
      final Evaluation e = g2(origin, end: 60);
      expect(e.passed, isFalse);
      expect(e.timedOut, isTrue);
      expect(e.reasons.first, startsWith('zaman aşımı'));
    });

    test('G2-14 marker hidden 1,0 s at the stop: passes; 1,5 s: unmeasurable',
        () {
      Point2? Function(double) hidden(double from, double to) =>
          (double t) => t > from && t < to ? null : moveTo(1.0)(t);
      expect(g2(hidden(4.0, 5.0)).passed, isTrue);
      final Evaluation e = g2(hidden(4.0, 5.5));
      expect(row(e, 'G2.stop').status, EvalStatus.unmeasurable);
      expect(e.passed, isFalse);
    });
  });

  group('G3 Şarj Etme', () {
    const Point2 station = Point2(1.0, 0);

    /// Robot drives to [stopAt] (reached at 2 + |stopAt| s) and stays.
    Evaluation g3({
      Point2 stopAt = const Point2(1.0, 0),
      List<double> charge = const <double>[],
      double end = 20,
      Point2? stationPoint = station,
      bool Function(double t)? charging,
      Point2? Function(double t)? pos,
    }) {
      final double len = math.sqrt(stopAt.x * stopAt.x + stopAt.y * stopAt.y);
      return evaluateTest(EvalInput(
        task: TaskKind.charging,
        end: sec(end),
        camera: camera(end,
            pos ?? moveTo(len, dir: Point2(stopAt.x / len, stopAt.y / len))),
        telemetry: telemetry(end, charging: charging),
        chargeStarts: <Duration>[for (final double c in charge) sec(c)],
        station: stationPoint,
      ));
    }

    test('G3-1 arrival 3,0, charge 6,0: Δ 3,0 s passed', () {
      final Evaluation e = g3(charge: <double>[6.0]);
      expect(e.passed, isTrue, reason: e.reasons.join(', '));
      expect(row(e, 'G3.delta').measured, startsWith('3,0 s'));
    });

    test('G3-2 Δ 5,0 passes, 5,1 fails', () {
      expect(g3(charge: <double>[8.0]).passed, isTrue);
      expect(g3(charge: <double>[8.1]).passed, isFalse);
    });

    test('G3-3 no charging within 60 s: timeout', () {
      final Evaluation e = g3(end: 60);
      expect(e.passed, isFalse);
      expect(e.timedOut, isTrue);
    });

    test('G3-4 stop 0,11 m from the station passes, 0,21 m fails', () {
      expect(g3(stopAt: const Point2(0.89, 0), charge: <double>[5]).passed,
          isTrue);
      final Evaluation e =
          g3(stopAt: const Point2(0.79, 0), charge: <double>[5]);
      expect(e.passed, isFalse);
      expect(e.timedOut, isFalse);
      expect(row(e, 'G3.station').status, EvalStatus.failed);
    });

    test('G3-5 negative Δ (charging on contact) passes', () {
      // Robot reaches 0,9 m (0,1 m from the station) at 2,9 s, charging
      // starts, it stops at 1,0 m at 3,0 s.
      final Evaluation e = g3(charge: <double>[2.9]);
      expect(e.passed, isTrue, reason: e.reasons.join(', '));
      expect(row(e, 'G3.delta').measured, startsWith('-0,1 s'));
    });

    test('G3-10 no event: telemetry change, start of the interval, "yaklaşık"',
        () {
      final Evaluation e = g3(charging: (double t) => t > 6);
      expect(e.passed, isTrue, reason: e.reasons.join(', '));
      expect(row(e, 'G3.delta').note, contains('yaklaşık'));
      expect(row(e, 'G3.delta').measured, startsWith('2,5 s'));
    });

    test('G3-15 charging starts outside the radius: failed', () {
      // At 2,7 s the robot is 0,30 m from the station.
      expect(g3(charge: <double>[2.7]).passed, isFalse);
    });

    test('G3-17 slow last approach: arrival is the last entry (r 0,01 m)',
        () {
      Point2 pos(double t) {
        if (t < 2) {
          return const Point2(0, 0);
        }
        if (t < 11.5) {
          return Point2((t - 2) * 0.1, 0);
        } // 0,95 m at 11,5
        if (t < 16.5) {
          return Point2(0.95 + (t - 11.5) * 0.01, 0);
        }
        return const Point2(1.0, 0);
      }

      final Evaluation e = g3(pos: pos, charge: <double>[19.5], end: 26);
      expect(e.passed, isTrue, reason: e.reasons.join(', '));
    });

    test('no station point: unmeasurable', () {
      final Evaluation e = g3(charge: <double>[6], stationPoint: null);
      expect(row(e, 'G3.station').status, EvalStatus.unmeasurable);
      expect(e.passed, isFalse);
    });
  });

  group('G4 Bütünleşik Görev', () {
    const Point2 station = Point2(0, 1.0);

    /// Go 1 m forward (2–3 s), wait [wait] s, go to the station at (0, 1)
    /// via (1, 1) … simplified: straight to the station, arrive, charge
    /// [delta] s after arrival.
    Evaluation g4({double wait = 5, double delta = 2, double end = 30}) {
      final double leave = 3 + wait;
      final double legLen = math.sqrt(2.0);
      Point2 pos(double t) {
        if (t < 2) {
          return const Point2(0, 0);
        }
        if (t < 3) {
          return Point2(t - 2, 0);
        }
        if (t < leave) {
          return const Point2(1, 0);
        }
        final double s = math.min((t - leave), legLen) / legLen;
        return Point2(1 - s, s);
      }

      final double arrive = leave + 1.45; // first frame at the station
      return evaluateTest(EvalInput(
        task: TaskKind.integrated,
        end: sec(end),
        camera: camera(end, pos),
        telemetry: telemetry(end),
        chargeStarts: <Duration>[sec(arrive + delta)],
        station: station,
      ));
    }

    test('G4-1 typical: passed, steps in order', () {
      final Evaluation e = g4();
      expect(e.passed, isTrue, reason: e.reasons.join(', '));
      final StepTimes s = e.steps!;
      expect(s.moveStarted! < s.waitStart!, isTrue);
      expect(s.waitEnd! <= s.arrival!, isTrue);
      expect(s.arrival! < s.chargeStart! + sec(0.001), isTrue);
    });

    test('G4-6 wait 4,9 s fails, 5,0 s passes', () {
      expect(g4(wait: 4.9).passed, isFalse);
      expect(g4(wait: 5.0).passed, isTrue);
    });

    test('G4-10 Δ 5,0 passes, 5,1 fails', () {
      expect(g4(delta: 5.0).passed, isTrue);
      expect(g4(delta: 5.1).passed, isFalse);
    });
  });

  group('O2 box', () {
    Evaluation boxCase(bool Function(double t) box,
            {PayloadDeclaration? declaration, Duration? fallenAt}) =>
        evaluateTest(EvalInput(
          task: TaskKind.staticBalance,
          end: sec(32),
          camera: camera(32, origin, box: box),
          telemetry: telemetry(32),
          declaration: declaration,
          boxFallenAt: fallenAt,
        ));

    test('O2-3 box hidden 2,0 s: still automatic', () {
      final Evaluation e = boxCase((double t) => !(t > 10 && t < 12));
      expect(row(e, 'O2').source, EvalSource.camera);
      expect(e.passed, isTrue);
    });

    test('O2-4/5/6 box hidden 2,1 s: the declaration decides', () {
      bool hidden(double t) => !(t > 10 && t < 12.15);
      expect(() => boxCase(hidden), throwsA(isA<DeclarationRequired>()));
      final Evaluation on =
          boxCase(hidden, declaration: PayloadDeclaration.onBoard);
      expect(on.passed, isTrue);
      expect(row(on, 'O2').source, EvalSource.declaration);
      expect(
          boxCase(hidden, declaration: PayloadDeclaration.dropped).passed,
          isFalse);
    });

    test('O2-7 camera evidence beats the declaration', () {
      final Evaluation e = boxCase((double t) => t < 8,
          declaration: PayloadDeclaration.onBoard, fallenAt: sec(8));
      expect(e.passed, isFalse);
      expect(row(e, 'O2').source, EvalSource.camera);
    });
  });

  test('[B] rows never decide (OB-1)', () {
    final Evaluation e = evaluateTest(EvalInput(
      task: TaskKind.staticBalance,
      end: sec(32),
      camera: camera(32, (double t) => Point2(0.4 * t / 32, 0)),
      telemetry: telemetry(32, tilt: (double t) => 30),
    ));
    expect(e.passed, isTrue);
    expect(
        e.criteria
            .where((CriterionResult r) => !r.decides)
            .every((CriterionResult r) => r.status == EvalStatus.info),
        isTrue);
  });

  test('thresholds come from SpecConfig', () {
    expect(SpecConfig.arrivalRadiusM, 0.01);
    expect(SpecConfig.boxUncertainAfter, const Duration(seconds: 2));
  });
}
