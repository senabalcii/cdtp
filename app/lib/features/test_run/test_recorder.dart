import '../../domain/task/test_task.dart';

/// Records the evidence for a test (video, MD-6). The test flow calls
/// [start] the moment "Testi Başlat" is pressed and [stop] when the test
/// ends; the camera implementation comes with MD-6.
abstract interface class TestRecorder {
  Future<void> start(TestRun run);

  Future<void> stop(TestRun run);
}

/// Implemented by recorders that can fail in the middle of a test (the
/// system stops the camera). The session shows the failure on S4.
abstract interface class RecorderFailures {
  set onFailure(void Function(Object error)? callback);
}

/// Placeholder until the camera recorder (MD-6) exists: records nothing.
class NoTestRecorder implements TestRecorder {
  const NoTestRecorder();

  @override
  Future<void> start(TestRun run) async {}

  @override
  Future<void> stop(TestRun run) async {}
}
