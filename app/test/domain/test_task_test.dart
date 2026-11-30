import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final CalibrationStatus calibrated =
      CalibrationStatus(calibratedAt: DateTime(2026, 11, 30, 21, 40));
  final CalibrationStatus withStation = CalibrationStatus(
      calibratedAt: DateTime(2026, 11, 30, 21, 40), hasStation: true);

  group('task requirements', () {
    test('only static balance runs without calibration', () {
      expect(TaskKind.staticBalance.needsCalibration, isFalse);
      expect(TaskKind.guidance.needsCalibration, isTrue);
      expect(TaskKind.charging.needsCalibration, isTrue);
      expect(TaskKind.integrated.needsCalibration, isTrue);
    });

    test('station point for charging and integrated only', () {
      expect(TaskKind.values.where((TaskKind t) => t.needsStation),
          <TaskKind>[TaskKind.charging, TaskKind.integrated]);
    });

    test('direction for guidance only', () {
      expect(TaskKind.values.where((TaskKind t) => t.needsDirection),
          <TaskKind>[TaskKind.guidance]);
    });
  });

  group('startBlockFor', () {
    StartBlock? block({
      bool link = true,
      TaskKind? task,
      ExpectedDirection? direction,
      CalibrationStatus calibration = CalibrationStatus.none,
    }) =>
        startBlockFor(
          linkUsable: link,
          task: task,
          direction: direction,
          calibration: calibration,
        );

    test('link is checked first', () {
      expect(block(link: false, task: TaskKind.staticBalance),
          StartBlock.notConnected);
      expect(block(link: false), StartBlock.notConnected);
    });

    test('a task must be chosen', () {
      expect(block(), StartBlock.noTask);
    });

    test('static balance starts without calibration', () {
      expect(block(task: TaskKind.staticBalance), isNull);
    });

    test('other tasks need calibration', () {
      for (final TaskKind t in <TaskKind>[
        TaskKind.guidance,
        TaskKind.charging,
        TaskKind.integrated,
      ]) {
        expect(block(task: t, direction: ExpectedDirection.forward),
            StartBlock.calibrationRequired,
            reason: t.name);
      }
    });

    test('charging and integrated need the station point', () {
      expect(block(task: TaskKind.charging, calibration: calibrated),
          StartBlock.stationRequired);
      expect(block(task: TaskKind.integrated, calibration: calibrated),
          StartBlock.stationRequired);
      expect(block(task: TaskKind.charging, calibration: withStation), isNull);
      expect(
          block(task: TaskKind.integrated, calibration: withStation), isNull);
    });

    test('guidance needs a direction', () {
      expect(block(task: TaskKind.guidance, calibration: calibrated),
          StartBlock.noDirection);
      for (final ExpectedDirection d in ExpectedDirection.values) {
        expect(
            block(
                task: TaskKind.guidance, calibration: calibrated, direction: d),
            isNull);
      }
    });

    test('camera and storage come after the task, before calibration', () {
      StartBlock? b(CameraCheck c, bool storage) => startBlockFor(
            linkUsable: true,
            task: TaskKind.guidance,
            direction: null,
            calibration: CalibrationStatus.none,
            camera: c,
            storageOk: storage,
          );
      expect(b(CameraCheck.denied, false), StartBlock.cameraDenied);
      expect(b(CameraCheck.notReady, false), StartBlock.cameraNotReady);
      expect(b(CameraCheck.ok, false), StartBlock.lowStorage);
      expect(b(CameraCheck.ok, true), StartBlock.calibrationRequired);
      expect(
          startBlockFor(
            linkUsable: true,
            task: null,
            direction: null,
            calibration: CalibrationStatus.none,
            camera: CameraCheck.denied,
          ),
          StartBlock.noTask);
      // Static balance is recorded too, so it also needs the camera.
      expect(
          startBlockFor(
            linkUsable: true,
            task: TaskKind.staticBalance,
            direction: null,
            calibration: CalibrationStatus.none,
            camera: CameraCheck.notReady,
          ),
          StartBlock.cameraNotReady);
    });

    test('direction is ignored for other tasks', () {
      expect(block(task: TaskKind.staticBalance), isNull);
    });
  });

  group('TestRun', () {
    final DateTime t0 = DateTime(2026, 11, 30, 12);

    test('elapsed follows now while running', () {
      final TestRun run = TestRun(
          task: TaskKind.staticBalance, startedAt: t0, calibrated: false);
      expect(run.isRunning, isTrue);
      expect(run.elapsedAt(t0.add(const Duration(milliseconds: 1250))),
          const Duration(milliseconds: 1250));
    });

    test('elapsed is never negative', () {
      final TestRun run = TestRun(
          task: TaskKind.staticBalance, startedAt: t0, calibrated: false);
      expect(run.elapsedAt(t0.subtract(const Duration(seconds: 1))),
          Duration.zero);
    });

    test('finish freezes elapsed and keeps the first end', () {
      final TestRun run = TestRun(
        task: TaskKind.guidance,
        direction: ExpectedDirection.backward,
        startedAt: t0,
        calibrated: true,
      );
      final TestRun done = run.finish(t0.add(const Duration(seconds: 31)));
      expect(done.isRunning, isFalse);
      expect(done.direction, ExpectedDirection.backward);
      expect(done.calibrated, isTrue);
      expect(done.elapsedAt(t0.add(const Duration(minutes: 10))),
          const Duration(seconds: 31));
      expect(done.finish(t0.add(const Duration(seconds: 40))).endedAt,
          done.endedAt);
    });

    test('an end before the start is clamped to the start', () {
      final TestRun run = TestRun(
          task: TaskKind.staticBalance, startedAt: t0, calibrated: false);
      expect(run.finish(t0.subtract(const Duration(seconds: 2))).endedAt, t0);
    });
  });
}
