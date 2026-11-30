import '../../domain/task/test_task.dart';

/// Records the evidence for a test (video, MD-6). The test flow calls
/// [start] the moment "Testi Başlat" is pressed and [stop] when the test
/// ends; the camera implementation comes with MD-6.
abstract interface class TestRecorder {
  Future<void> start(TestRun run);

  Future<void> stop(TestRun run);
}

/// Placeholder until the camera recorder (MD-6) exists: records nothing.
class NoTestRecorder implements TestRecorder {
  const NoTestRecorder();

  @override
  Future<void> start(TestRun run) async {}

  @override
  Future<void> stop(TestRun run) async {}
}
