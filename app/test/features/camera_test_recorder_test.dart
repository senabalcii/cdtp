import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/test_run/camera_test_recorder.dart';
import 'package:cdtp_app/features/test_run/test_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_camera.dart';

void main() {
  late DateTime now;
  late FakeCameraService camera;
  final DateTime t0 = DateTime(2026, 11, 30, 12);

  setUp(() {
    now = t0;
    camera = FakeCameraService(now: () => now);
  });

  TestRun run() => TestRun(
      task: TaskKind.staticBalance, startedAt: t0, calibrated: false);

  test('start records the video offset and time-stamps frames', () async {
    await camera.open();
    final CameraTestRecorder r = CameraTestRecorder(camera);
    final List<Duration> seen = <Duration>[];
    r.onFrame = (CameraFrame f, Duration t) => seen.add(t);
    now = t0.add(const Duration(milliseconds: 150));
    await r.start(run());
    expect(camera.isRecording, isTrue);
    expect(r.log!.videoOffset, const Duration(milliseconds: 150));
    for (int i = 1; i <= 3; i++) {
      now = t0.add(Duration(milliseconds: 150 + i * 50));
      camera.frame();
    }
    expect(seen, <Duration>[
      const Duration(milliseconds: 200),
      const Duration(milliseconds: 250),
      const Duration(milliseconds: 300),
    ]);
    await r.stop(run());
    expect(camera.isRecording, isFalse);
    final RecordingResult res = r.result!;
    expect(res.videoPath, '/tmp/test-video.mp4');
    expect(res.videoOffset, const Duration(milliseconds: 150));
    expect(res.frameCount, 3);
    expect(res.averageFps, closeTo(20, 0.01));
    r.dispose();
  });

  test('start fails when the camera is not ready', () async {
    final CameraTestRecorder r = CameraTestRecorder(camera);
    await expectLater(r.start(run()), throwsStateError);
    r.dispose();
  });

  test('stop without a recording does nothing', () async {
    final CameraTestRecorder r = CameraTestRecorder(camera);
    await r.stop(run());
    expect(camera.stopCalls, 0);
    expect(r.result, isNull);
    r.dispose();
  });

  test('session shows a recording error and keeps the test running',
      () async {
    await camera.open();
    camera.failStart = true;
    final CameraTestRecorder r = CameraTestRecorder(camera);
    final TestSessionController s =
        TestSessionController(recorder: r, now: () => now);
    s.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
    await Future<void>.delayed(Duration.zero);
    expect(s.isRunning, isTrue);
    expect(s.recordingError, 'Video kaydı başlamadı: Kamera hazır değil');
    s.finish();
    // A new test clears the error.
    camera.failStart = false;
    s.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
    await Future<void>.delayed(Duration.zero);
    expect(s.recordingError, isNull);
    s.finish();
    await Future<void>.delayed(Duration.zero);
    expect(r.result, isNotNull);
    s.dispose();
    r.dispose();
  });
}
