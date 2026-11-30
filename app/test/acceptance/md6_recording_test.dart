// MD-6 K2 (video + analysis frames during the test), K3 (every frame can be
// mapped to the test start) and K4 (6 min without a break; low storage is
// reported before the test). Real fps / 720p: docs/test-plans/MD-6-manual.md.
import 'dart:async';

import 'package:cdtp_app/core/camera_config.dart';
import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/domain/camera/frame_log.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/test_run/camera_test_recorder.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:cdtp_app/features/test_run/test_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_camera.dart';
import 'md6_harness.dart';

/// Fake camera whose recording starts only when the test says so.
class _SlowStartCamera extends FakeCameraService {
  _SlowStartCamera({super.now});

  final Completer<void> gate = Completer<void>();

  @override
  Future<void> startRecording({
    required void Function(CameraFrame frame) onFrame,
    required void Function(DateTime startedAt) onStarted,
  }) async {
    await gate.future;
    await super.startRecording(onFrame: onFrame, onStarted: onStarted);
  }
}

void main() {
  group('K2 recording during the test (S2 -> S4)', () {
    testWidgets('start records, S4 shows the live preview, finish stops',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start();
      expect(h.camera.isRecording, isFalse, reason: 'no recording on S2');
      await h.pressStart();
      expect(find.byType(LiveTestScreen), findsOneWidget);
      expect(h.camera.isRecording, isTrue);
      expect(find.byKey(const Key('livePreview')), findsOneWidget);
      expect(find.byKey(const Key('recordingErrorBanner')), findsNothing);
      await h.runFor(const Duration(seconds: 3), perSecond: 30);
      await h.holdFinish();
      expect(find.byType(LiveTestScreen), findsNothing);
      expect(h.camera.isRecording, isFalse);
      expect(h.camera.stopCalls, 1);
      expect(h.camera.status, CameraStatus.ready,
          reason: 'camera stays ready for the next test');
      await h.finish();
    });

    testWidgets('second test records again', (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start();
      await h.pressStart();
      await h.runFor(const Duration(seconds: 2));
      await h.holdFinish();
      await h.pressStart();
      expect(h.camera.isRecording, isTrue);
      await h.holdFinish();
      expect(h.camera.stopCalls, 2);
      await h.finish();
    });

    testWidgets(
        'recording that cannot start: S4 banner, stopwatch runs, finish works',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(failStart: true);
      await h.pressStart();
      expect(find.byKey(const Key('recordingErrorBanner')), findsOneWidget);
      expect(find.textContaining('Video kaydı başlamadı'), findsOneWidget);
      expect(find.textContaining('rapor videosuz olacak'), findsOneWidget);
      await h.runFor(const Duration(seconds: 2));
      expect(tester.widget<Text>(find.byKey(const Key('elapsed'))).data,
          startsWith('00:02'));
      await h.holdFinish();
      expect(find.byType(LiveTestScreen), findsNothing);
      await h.finish();
    });

    test('analysis rate: 30 fps in gives about 30 fps, 15 fps reaches the '
        'minimum', () {
      for (final int fps in <int>[30, 15]) {
        final DateTime t0 = DateTime(2026, 11, 30, 10);
        final FrameLog log = FrameLog(
          testStartedAt: t0,
          gapWarning: CameraConfig.frameGapWarning,
          fpsWindow: CameraConfig.fpsWindow,
        );
        final int stepUs = 1000000 ~/ fps;
        for (int i = 0; i < fps * 10; i++) {
          log.frame(t0.add(Duration(microseconds: i * stepUs)));
        }
        expect(log.averageFps, closeTo(fps, 0.1));
        expect(log.recentFps, closeTo(fps, 0.1));
        expect(log.averageFps! >= CameraConfig.minAnalysisFps - 0.1, isTrue);
        expect(log.gapCount, 0);
      }
    });

    test('a 1 s freeze is counted as a gap', () {
      final DateTime t0 = DateTime(2026, 11, 30, 10);
      final FrameLog log = FrameLog(
          testStartedAt: t0, gapWarning: CameraConfig.frameGapWarning);
      log.frame(t0);
      log.frame(t0.add(const Duration(milliseconds: 33)));
      log.frame(t0.add(const Duration(milliseconds: 1033)));
      log.frame(t0.add(const Duration(milliseconds: 1066)));
      expect(log.gapCount, 1);
      expect(log.longestGap, const Duration(milliseconds: 1000));
    });

    test('config: 720p and 15 fps minimum', () {
      expect(CameraConfig.minVideoHeight, greaterThanOrEqualTo(720));
      expect(CameraConfig.minAnalysisFps, greaterThanOrEqualTo(15));
    });
  });

  group('K3 frames mapped to the test start', () {
    final DateTime t0 = DateTime(2026, 11, 30, 12);
    late DateTime now;

    setUp(() => now = t0);

    test('start time is taken before the camera starts; start latency '
        'becomes the video offset', () async {
      final _SlowStartCamera camera = _SlowStartCamera(now: () => now);
      await camera.open();
      final CameraTestRecorder rec = CameraTestRecorder(camera);
      final List<(int, Duration)> frames = <(int, Duration)>[];
      rec.onFrame = (CameraFrame f, Duration t) =>
          frames.add((f.receivedAt.difference(t0).inMilliseconds, t));
      final TestSessionController s =
          TestSessionController(recorder: rec, now: () => now);
      final TestRun run =
          s.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      expect(run.startedAt, t0);
      // The platform needs 420 ms to start the recording.
      now = t0.add(const Duration(milliseconds: 420));
      camera.gate.complete();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(camera.isRecording, isTrue);
      expect(rec.log!.testStartedAt, t0);
      expect(rec.log!.videoOffset, const Duration(milliseconds: 420));
      for (final int ms in <int>[453, 486, 1000, 30000]) {
        now = t0.add(Duration(milliseconds: ms));
        camera.frame();
      }
      expect(frames.map(((int, Duration) e) => e.$2.inMilliseconds),
          <int>[453, 486, 1000, 30000]);
      // A time t in the video file is test time videoOffset + t.
      final Duration videoT = const Duration(milliseconds: 1000) -
          rec.log!.videoOffset!;
      expect(rec.log!.videoOffset! + videoT, const Duration(seconds: 1));
      now = t0.add(const Duration(seconds: 31));
      s.finish();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      final RecordingResult res = rec.result!;
      expect(res.videoOffset, const Duration(milliseconds: 420));
      expect(res.frameCount, 4);
      expect(s.recordingError, isNull);
      s.dispose();
      rec.dispose();
      camera.dispose();
    });

    test('frames and the stopwatch use the same clock as the test start '
        '(ADR-010, MD-5 Ö1)', () async {
      final FakeCameraService camera = FakeCameraService(now: () => now);
      await camera.open();
      final CameraTestRecorder rec = CameraTestRecorder(camera);
      Duration? frameT;
      rec.onFrame = (CameraFrame f, Duration t) => frameT = t;
      final TestSessionController s =
          TestSessionController(recorder: rec, now: () => now);
      s.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      await Future<void>.delayed(Duration.zero);
      now = t0.add(const Duration(seconds: 12, milliseconds: 300));
      camera.frame();
      expect(frameT, s.elapsed);
      s.finish();
      await Future<void>.delayed(Duration.zero);
      s.dispose();
      rec.dispose();
      camera.dispose();
    });

    test('frames before the start are clamped to zero, not negative', () {
      final FrameLog log = FrameLog(testStartedAt: t0);
      expect(log.frame(t0.subtract(const Duration(milliseconds: 40))),
          Duration.zero);
      log.videoStarted(t0.subtract(const Duration(milliseconds: 10)));
      expect(log.videoOffset, Duration.zero);
    });
  });

  group('K4 six minutes without a break', () {
    test('longest recording covers G4 timeout + charge window', () {
      expect(CameraConfig.longestRecording,
          greaterThanOrEqualTo(const Duration(minutes: 6)));
      expect(
          CameraConfig.longestRecording >=
              SpecConfig.integratedTimeout + SpecConfig.chargeStartWithin,
          isTrue);
    });

    test('6 min at 30 fps: every frame time-stamped, no gap', () async {
      final DateTime t0 = DateTime(2026, 11, 30, 14);
      DateTime now = t0;
      final FakeCameraService camera = FakeCameraService(now: () => now);
      await camera.open();
      final CameraTestRecorder rec = CameraTestRecorder(camera);
      int seen = 0;
      Duration last = Duration.zero;
      bool monotonic = true;
      rec.onFrame = (CameraFrame f, Duration t) {
        seen++;
        if (t < last) {
          monotonic = false;
        }
        last = t;
      };
      final TestRun run = TestRun(
          task: TaskKind.integrated, startedAt: t0, calibrated: true);
      await rec.start(run);
      const int fps = 30;
      final int total = CameraConfig.longestRecording.inSeconds * fps;
      for (int i = 1; i <= total; i++) {
        now = t0.add(Duration(microseconds: i * 1000000 ~/ fps));
        camera.frame();
      }
      expect(camera.isRecording, isTrue);
      await rec.stop(run.finish(now));
      final RecordingResult res = rec.result!;
      expect(seen, total);
      expect(monotonic, isTrue);
      expect(res.frameCount, total);
      expect(res.gapCount, 0);
      expect(res.longestGap.inMilliseconds, lessThanOrEqualTo(34));
      expect(res.averageFps, closeTo(30, 0.05));
      expect(last, CameraConfig.longestRecording);
      rec.dispose();
      camera.dispose();
    });

    testWidgets('S4 keeps recording for 6 min (no stop, close or banner)',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(task: TaskKind.integrated);
      // G4 needs calibration with station: bypass the gate through setup.
      h.setup.setCalibration(CalibrationStatus(
          calibratedAt: h.now, hasStation: true));
      await tester.pump();
      expect(h.startEnabled, isTrue, reason: h.reason);
      await h.pressStart();
      await h.runFor(CameraConfig.longestRecording);
      expect(h.camera.isRecording, isTrue);
      expect(h.camera.stopCalls, 0);
      expect(h.camera.closeCalls, 0);
      expect(find.byKey(const Key('recordingErrorBanner')), findsNothing);
      expect(tester.widget<Text>(find.byKey(const Key('elapsed'))).data,
          startsWith('06:00'));
      await h.holdFinish();
      expect(h.camera.stopCalls, 1);
      await h.finish();
    });
  });

  group('K4 storage checked before the test', () {
    testWidgets('exactly the minimum is enough', (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(free: CameraConfig.minFreeBytes);
      expect(h.startEnabled, isTrue);
      await h.finish();
    });

    testWidgets('one byte less blocks the start with the needed size',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(free: CameraConfig.minFreeBytes - 1);
      expect(h.startEnabled, isFalse);
      // 360 s x 1,5 MB/s + 100 MB = 640 MB.
      expect(h.reason, 'Depolama yetersiz: en az 640 MB boş alan gerekli');
      await h.finish();
    });

    test('minimum covers 6 min of 720p video at 12 Mbit/s', () {
      const int bytes12Mbit6Min = 12 * 1000 * 1000 ~/ 8 * 360;
      expect(CameraConfig.minFreeBytes, greaterThan(bytes12Mbit6Min));
    });

    testWidgets('unknown free space does not block',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(free: null);
      expect(h.startEnabled, isTrue);
      await h.finish();
    });

    testWidgets('storage is checked again after a test and on return',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start();
      await h.pressStart();
      h.device.free = 100 * 1000 * 1000;
      await h.holdFinish();
      h.send();
      await h.deliver();
      expect(h.startEnabled, isFalse, reason: 'checked after the test');
      expect(h.reason, startsWith('Depolama yetersiz'));
      h.device.free = 5 * 1000 * 1000 * 1000;
      await h.lifecycle(AppLifecycleState.inactive);
      await h.lifecycle(AppLifecycleState.resumed);
      expect(h.startEnabled, isTrue, reason: 'checked on return');
      await h.finish();
    });
  });
}
