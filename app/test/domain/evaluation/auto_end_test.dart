import 'package:cdtp_app/domain/evaluation/auto_end.dart';
import 'package:cdtp_app/domain/evaluation/eval_input.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

import 'eval_scene.dart';

Point2 origin(double t) => const Point2(0, 0);

AutoEndReason? at(
  TaskKind task,
  double now,
  Point2? Function(double t) pos, {
  List<double> charge = const <double>[],
  Point2? station,
}) =>
    checkAutoEnd(EvalInput(
      task: task,
      direction: ExpectedDirection.forward,
      end: sec(now),
      camera: camera(now, pos),
      telemetry: telemetry(now),
      chargeStarts: <Duration>[for (final double c in charge) sec(c)],
      station: station,
    ));

void main() {
  test('a fall ends every task at once', () {
    for (final TaskKind task in TaskKind.values) {
      final EvalInput fell = EvalInput(
        task: task,
        direction: ExpectedDirection.forward,
        end: sec(10),
        camera: camera(10, origin),
        telemetry: telemetry(10, tilt: (double t) => t > 6 ? 80 : 0),
      );
      expect(checkAutoEnd(fell), AutoEndReason.fallen, reason: '$task');
    }
    expect(at(TaskKind.staticBalance, 10, origin), isNull);
  });

  test('G1: a fall after 30 s only completes the task', () {
    expect(
        checkAutoEnd(EvalInput(
          task: TaskKind.staticBalance,
          end: sec(31.6),
          camera: camera(31.6, origin),
          telemetry: telemetry(31.6, tilt: (double t) => t > 30.6 ? 80 : 0),
        )),
        AutoEndReason.completed);
  });

  test('G1 ends at 32 s', () {
    expect(at(TaskKind.staticBalance, 31.9, origin), isNull);
    expect(at(TaskKind.staticBalance, 32, origin), AutoEndReason.completed);
  });

  test('G2 ends 3 s after stopping at ≥ 0,80 m, not before', () {
    expect(at(TaskKind.guidance, 5.9, moveTo(1.0)), isNull);
    expect(at(TaskKind.guidance, 6.1, moveTo(1.0)), AutoEndReason.completed);
  });

  test('G2 does not end at an intermediate stop below 0,80 m', () {
    expect(at(TaskKind.guidance, 10, moveTo(0.5)), isNull);
  });

  test('G2 without movement times out at 60 s', () {
    expect(at(TaskKind.guidance, 59.9, origin), isNull);
    expect(at(TaskKind.guidance, 60, origin), AutoEndReason.timeout);
  });

  test('G3 ends when the robot is still at the station after charging', () {
    const Point2 station = Point2(1.0, 0);
    expect(at(TaskKind.charging, 5.0, moveTo(1.0), station: station), isNull);
    expect(
        at(TaskKind.charging, 6.5, moveTo(1.0),
            charge: <double>[6.0], station: station),
        AutoEndReason.completed);
  });

  test('G3 ends at charging + 5 s at the latest, times out without charging',
      () {
    const Point2 station = Point2(3.0, 0); // never reached
    expect(
        at(TaskKind.charging, 10.9, moveTo(1.0),
            charge: <double>[6.0], station: station),
        isNull);
    expect(
        at(TaskKind.charging, 11.1, moveTo(1.0),
            charge: <double>[6.0], station: station),
        AutoEndReason.completed);
    expect(at(TaskKind.charging, 60, moveTo(1.0), station: station),
        AutoEndReason.timeout);
  });
}
