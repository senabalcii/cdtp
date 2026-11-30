import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/test_run/test_recorder.dart';
import 'package:cdtp_app/features/test_run/test_session_controller.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

class _SpyRecorder implements TestRecorder {
  final List<String> calls = <String>[];
  final List<TestRun> runs = <TestRun>[];

  @override
  Future<void> start(TestRun run) async {
    calls.add('start');
    runs.add(run);
  }

  @override
  Future<void> stop(TestRun run) async {
    calls.add('stop');
    runs.add(run);
  }
}

class _FailingRecorder implements TestRecorder {
  @override
  Future<void> start(TestRun run) => Future<void>.error(StateError('camera'));

  @override
  Future<void> stop(TestRun run) => Future<void>.error(StateError('camera'));
}

void main() {
  test('start takes the time stamp and starts the recorder with it', () {
    fakeAsync((FakeAsync async) {
      final _SpyRecorder recorder = _SpyRecorder();
      final TestSessionController c =
          TestSessionController(recorder: recorder);
      final DateTime before = clock.now();
      final TestRun run = c.start(
        task: TaskKind.staticBalance,
        calibration: CalibrationStatus.none,
      );
      async.flushMicrotasks();
      expect(run.startedAt, before);
      expect(c.isRunning, isTrue);
      expect(recorder.calls, <String>['start']);
      expect(identical(recorder.runs.single, run), isTrue);
      expect(run.calibrated, isFalse);
      c.dispose();
    });
  });

  test('stopwatch ticks every 0,1 s while running', () {
    fakeAsync((FakeAsync async) {
      final TestSessionController c = TestSessionController();
      int notified = 0;
      c.addListener(() => notified++);
      c.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      notified = 0;
      async.elapse(const Duration(milliseconds: 1050));
      expect(notified, 10);
      expect(c.elapsed, const Duration(milliseconds: 1050));
      c.dispose();
    });
  });

  test('finish freezes the time, stops ticking and stops the recorder', () {
    fakeAsync((FakeAsync async) {
      final _SpyRecorder recorder = _SpyRecorder();
      final TestSessionController c =
          TestSessionController(recorder: recorder);
      c.start(
        task: TaskKind.guidance,
        direction: ExpectedDirection.forward,
        calibration: CalibrationStatus(calibratedAt: clock.now()),
      );
      async.elapse(const Duration(seconds: 31, milliseconds: 400));
      final TestRun done = c.finish()!;
      async.flushMicrotasks();
      expect(done.isRunning, isFalse);
      expect(done.direction, ExpectedDirection.forward);
      expect(done.calibrated, isTrue);
      expect(recorder.calls, <String>['start', 'stop']);
      expect(recorder.runs.last.endedAt, done.endedAt);
      int notified = 0;
      c.addListener(() => notified++);
      async.elapse(const Duration(seconds: 5));
      expect(notified, 0);
      expect(c.elapsed, const Duration(seconds: 31, milliseconds: 400));
      expect(async.periodicTimerCount, 0);
      // A second finish changes nothing.
      expect(c.finish()!.endedAt, done.endedAt);
      expect(recorder.calls, <String>['start', 'stop']);
      c.dispose();
    });
  });

  test('direction is only kept for guidance', () {
    fakeAsync((FakeAsync async) {
      final TestSessionController c = TestSessionController();
      final TestRun run = c.start(
        task: TaskKind.staticBalance,
        direction: ExpectedDirection.backward,
        calibration: CalibrationStatus.none,
      );
      expect(run.direction, isNull);
      c.dispose();
    });
  });

  test('cannot start twice; can start again after finishing', () {
    fakeAsync((FakeAsync async) {
      final TestSessionController c = TestSessionController();
      c.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      expect(
          () => c.start(
              task: TaskKind.staticBalance,
              calibration: CalibrationStatus.none),
          throwsStateError);
      c.finish();
      async.elapse(const Duration(seconds: 1));
      final TestRun second = c.start(
          task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      expect(c.run, same(second));
      expect(c.elapsed, Duration.zero);
      c.dispose();
    });
  });

  test('recorder errors do not break the test flow', () {
    fakeAsync((FakeAsync async) {
      final TestSessionController c =
          TestSessionController(recorder: _FailingRecorder());
      c.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      async.flushMicrotasks();
      expect(c.isRunning, isTrue);
      expect(c.finish()!.isRunning, isFalse);
      async.flushMicrotasks();
      c.dispose();
    });
  });

  test('finish without a run returns null', () {
    final TestSessionController c = TestSessionController();
    expect(c.finish(), isNull);
    expect(c.elapsed, Duration.zero);
    c.dispose();
  });

  test('dispose stops the ticker', () {
    fakeAsync((FakeAsync async) {
      final TestSessionController c = TestSessionController();
      c.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      c.dispose();
      expect(async.periodicTimerCount, 0);
    });
  });
}
