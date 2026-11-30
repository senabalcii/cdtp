import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../../domain/task/test_task.dart';
import 'test_recorder.dart';

/// Runs one test at a time: takes the start time, starts the recorder,
/// ticks the stopwatch every 0,1 s and ends the test (MD-5).
class TestSessionController extends ChangeNotifier {
  TestSessionController({
    TestRecorder recorder = const NoTestRecorder(),
    DateTime Function()? now,
  })  : _recorder = recorder,
        _now = now ?? (() => clock.now()) {
    final TestRecorder r = _recorder;
    if (r is RecorderFailures) {
      r.onFailure = (Object e) {
        final TestRun? run = _run;
        if (run != null && run.isRunning) {
          _fail('Video kaydı kesildi', e, run);
        }
      };
    }
  }

  /// Stopwatch refresh; matches the 0,1 s display resolution.
  static const Duration tick = Duration(milliseconds: 100);

  final TestRecorder _recorder;
  final DateTime Function() _now;
  Timer? _ticker;
  bool _disposed = false;

  TestRun? _run;
  String? _recordingError;

  /// Set when the video could not be started or saved; S4 shows it.
  /// The test itself keeps running (the decision does not depend on it,
  /// the record will say the video is missing).
  String? get recordingError => _recordingError;

  Future<void>? _stopping;

  /// Completes when the recorder has finished saving the last test (with
  /// or without an error in [recordingError]).
  Future<void> get lastStop => _stopping ?? Future<void>.value();

  /// The current test, or the last finished one.
  TestRun? get run => _run;

  bool get isRunning => _run?.isRunning ?? false;

  /// Elapsed time of the current (or last) test.
  Duration get elapsed => _run?.elapsedAt(_now()) ?? Duration.zero;

  /// Starts a test. The start time is taken first, before anything else,
  /// so the recorder and the stopwatch share it. Throws when a test is
  /// already running.
  TestRun start({
    required TaskKind task,
    ExpectedDirection? direction,
    required CalibrationStatus calibration,
  }) {
    if (isRunning) {
      throw StateError('A test is already running');
    }
    final DateTime startedAt = _now();
    final TestRun run = TestRun(
      task: task,
      direction: task.needsDirection ? direction : null,
      startedAt: startedAt,
      calibrated: calibration.isCalibrated,
    );
    _run = run;
    _recordingError = null;
    unawaited(_recorder.start(run).catchError((Object e) {
      _fail('Video kaydı başlamadı', e, run);
    }));
    _ticker?.cancel();
    _ticker = Timer.periodic(tick, (_) => _notify());
    _notify();
    return run;
  }

  /// Ends the running test and returns it; returns the last run unchanged
  /// when nothing is running.
  TestRun? finish() {
    final TestRun? current = _run;
    if (current == null || !current.isRunning) {
      return current;
    }
    final TestRun done = current.finish(_now());
    _run = done;
    _ticker?.cancel();
    _ticker = null;
    _stopping = _recorder.stop(done).catchError((Object e) {
      _fail('Video kaydı kaydedilemedi', e, done);
    });
    _notify();
    return done;
  }

  void _fail(String what, Object error, TestRun run) {
    if (!identical(_run, run) && _run?.startedAt != run.startedAt) {
      return; // A newer test is running.
    }
    if (_recordingError != null) {
      return; // Keep the first problem of this test.
    }
    final String detail =
        error is StateError ? error.message : 'beklenmeyen kamera hatası';
    _recordingError = '$what: $detail';
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _ticker = null;
    super.dispose();
  }
}
