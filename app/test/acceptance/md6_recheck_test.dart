// MD-6 re-review checks (Tester): fixes for review Z1, Z2 and the Ö items
// that changed behaviour (denied-card retry, low-resolution notice,
// "KAYIT YOK", video warning on S2, lifecycle after the Z2 change).
import 'package:cdtp_app/core/camera_config.dart';
import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/test_run/camera_test_recorder.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:cdtp_app/features/test_run/test_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_camera.dart';
import 'md4_harness.dart' show loadRoboto;
import 'md6_harness.dart';

/// Fake camera that opens with a given video size.
class _SizedCamera extends FakeCameraService {
  _SizedCamera(this.size, {super.now});

  final Size size;

  @override
  Size? get videoSize => size;
}

void main() {
  setUpAll(() async {
    await loadRoboto();
  });

  String recordLabel(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('recordLabel'))).data!;

  group('Z2 permission prompt / lifecycle', () {
    testWidgets('system dialog on top (inactive only) keeps the camera',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start();
      await h.lifecycle(AppLifecycleState.inactive);
      expect(h.camera.closeCalls, 0);
      expect(h.camera.status, CameraStatus.ready);
      expect(h.startEnabled, isTrue);
      await h.lifecycle(AppLifecycleState.resumed);
      expect(h.camera.openCalls, 1);
      await h.finish();
    });

    testWidgets('denied, then a real background spell: asked once again',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(openResult: CameraStatus.denied);
      for (final AppLifecycleState s in <AppLifecycleState>[
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        await h.lifecycle(s);
      }
      expect(h.camera.openCalls, 2);
      expect(find.byKey(const Key('cameraNotice')), findsOneWidget);
      // The prompt closing again (inactive -> resumed) does not loop.
      await h.lifecycle(AppLifecycleState.inactive);
      await h.lifecycle(AppLifecycleState.resumed);
      expect(h.camera.openCalls, 2);
      await h.finish();
    });

    testWidgets('denied card: Tekrar dene opens the camera again',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(openResult: CameraStatus.denied);
      final Finder retry = find.byKey(const Key('cameraNoticeRetry'));
      await tester.ensureVisible(retry);
      await tester.pump();
      expect(find.descendant(of: retry, matching: find.text('Tekrar dene')),
          findsOneWidget);
      expect(tester.getSize(retry).height, greaterThanOrEqualTo(48));
      // Still refused: card stays, start blocked.
      await tester.tap(retry);
      await tester.pump();
      expect(h.camera.openCalls, 2);
      expect(h.reason, 'Kamera izni yok');
      // Permission given meanwhile in the system settings.
      h.camera.openResult = CameraStatus.ready;
      await tester.tap(retry);
      await tester.pump();
      expect(h.camera.openCalls, 3);
      expect(find.byKey(const Key('cameraNotice')), findsNothing);
      expect(h.startEnabled, isTrue);
      expect(h.device.settingsOpened, 0);
      await h.finish();
    });

    testWidgets('failed card has a single Tekrar dene (no settings button)',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(openResult: CameraStatus.failed);
      expect(find.text('Tekrar dene'), findsOneWidget);
      expect(find.text('Ayarları aç'), findsNothing);
      expect(find.byKey(const Key('cameraNoticeRetry')), findsNothing);
      await h.finish();
    });

    testWidgets('background during a recording: no reopen, recording goes on',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start();
      await h.pressStart();
      for (final AppLifecycleState s in <AppLifecycleState>[
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        await h.lifecycle(s);
      }
      expect(h.camera.openCalls, 1);
      expect(h.camera.closeCalls, 0);
      expect(h.camera.isRecording, isTrue);
      expect(recordLabel(tester), 'KAYIT');
      await h.holdFinish();
      expect(h.camera.stopCalls, 1);
      expect(find.byKey(const Key('videoWarning')), findsNothing);
      await h.finish();
    });
  });

  group('Z1 video problems reach the user', () {
    testWidgets('interruption: S4 banner + KAYIT YOK, S2 warning, dismissable',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(
          cameraFactory: (DateTime Function() now) =>
              InterruptibleCamera(now: now));
      await h.pressStart();
      await h.deliver();
      expect(recordLabel(tester), 'KAYIT');
      await h.runFor(const Duration(seconds: 2));
      (h.camera as InterruptibleCamera).interrupt();
      await h.deliver();
      expect(recordLabel(tester), 'KAYIT YOK');
      expect(find.textContaining('Video kaydı kesildi'), findsOneWidget);
      // The stopwatch keeps running.
      await h.runFor(const Duration(seconds: 2));
      expect(tester.widget<Text>(find.byKey(const Key('elapsed'))).data,
          startsWith('00:04'));
      await h.holdFinish();
      expect(find.byType(LiveTestScreen), findsNothing);
      final Finder card = find.byKey(const Key('videoWarning'));
      expect(card, findsOneWidget);
      expect(
          find.descendant(
              of: card, matching: find.textContaining('Son testin videosu yok')),
          findsOneWidget);
      // The first problem is kept (not overwritten by the stop error).
      expect(
          find.descendant(
              of: card, matching: find.textContaining('Video kaydı kesildi')),
          findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Kapat'));
      await tester.pump();
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pump();
      expect(card, findsNothing);
      await h.finish();
    });

    testWidgets('stop failure shows the warning card on S2',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(
          cameraFactory: (DateTime Function() now) =>
              StopFailsCamera(now: now));
      await h.pressStart();
      await h.holdFinish();
      expect(find.byKey(const Key('videoWarning')), findsOneWidget);
      expect(find.textContaining('Video kaydı kaydedilemedi'), findsOneWidget);
      await h.finish();
    });

    testWidgets('a good test after a failed start shows no warning',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(failStart: true);
      await h.pressStart();
      expect(recordLabel(tester), 'KAYIT YOK');
      await h.holdFinish();
      expect(find.byKey(const Key('videoWarning')), findsOneWidget);
      expect(find.textContaining('Video kaydı başlamadı'), findsOneWidget);
      h.camera.failStart = false;
      h.send();
      await h.deliver();
      expect(h.startEnabled, isTrue, reason: h.reason);
      await h.pressStart();
      expect(recordLabel(tester), 'KAYIT');
      expect(find.byKey(const Key('recordingErrorBanner')), findsNothing);
      await h.holdFinish();
      expect(find.byKey(const Key('videoWarning')), findsNothing);
      await h.finish();
    });

    test('non-StateError errors are not shown raw', () async {
      final DateTime t0 = DateTime(2026, 12, 1, 10);
      final _ThrowingCamera camera = _ThrowingCamera(now: () => t0);
      await camera.open();
      final CameraTestRecorder rec = CameraTestRecorder(camera);
      final TestSessionController s =
          TestSessionController(recorder: rec, now: () => t0);
      s.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      await Future<void>.delayed(Duration.zero);
      expect(s.recordingError,
          'Video kaydı başlamadı: beklenmeyen kamera hatası');
      expect(s.recordingError, isNot(contains('PlatformException')));
      s.finish();
      await s.lastStop;
      s.dispose();
      rec.dispose();
      camera.dispose();
    });

    test('interruption after the test has ended is not reported', () async {
      DateTime now = DateTime(2026, 12, 1, 10);
      final InterruptibleCamera camera = InterruptibleCamera(now: () => now);
      await camera.open();
      final CameraTestRecorder rec = CameraTestRecorder(camera);
      final TestSessionController s =
          TestSessionController(recorder: rec, now: () => now);
      s.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 5));
      s.finish();
      await s.lastStop;
      expect(s.recordingError, isNull);
      expect(rec.result, isNotNull);
      camera.interrupt();
      expect(s.recordingError, isNull);
      s.dispose();
      rec.dispose();
      camera.dispose();
    });
  });

  group('Ö3 low resolution notice', () {
    testWidgets('camera below 720p: notice on S2, start still allowed',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(
          cameraFactory: (DateTime Function() now) =>
              _SizedCamera(const Size(640, 480), now: now));
      final Finder notice = find.byKey(const Key('lowResolutionNotice'));
      await tester.ensureVisible(notice);
      await tester.pump();
      expect(tester.widget<Text>(notice).data, contains('480p'));
      expect(tester.widget<Text>(notice).data, contains('720p'));
      expect(h.startEnabled, isTrue);
      await h.finish();
    });

    for (final Size size in <Size>[const Size(1280, 720), const Size(720, 1280)]) {
      testWidgets('exactly 720p (${size.width.round()}x${size.height.round()}) '
          'shows no notice', (WidgetTester tester) async {
        final Md6Harness h = Md6Harness(tester);
        await h.start(
            cameraFactory: (DateTime Function() now) =>
                _SizedCamera(size, now: now));
        expect(find.byKey(const Key('lowResolutionNotice')), findsNothing);
        await h.finish();
      });
    }

    testWidgets('notice only while ready (denied card wins)',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(
          openResult: CameraStatus.denied,
          cameraFactory: (DateTime Function() now) =>
              _SizedCamera(const Size(640, 480), now: now));
      expect(find.byKey(const Key('lowResolutionNotice')), findsNothing);
      expect(find.byKey(const Key('cameraNotice')), findsOneWidget);
      await h.finish();
    });
  });

  test('Ö10 longest recording follows the spec timeouts', () {
    expect(
        CameraConfig.longestRecording,
        SpecConfig.integratedTimeout +
            SpecConfig.chargeStartWithin +
            CameraConfig.recordingMargin);
    expect(CameraConfig.longestRecording, const Duration(minutes: 6));
    expect(CameraConfig.minFreeBytes, 640 * 1000 * 1000);
  });

  group('layout x2.0 on 320x568', () {
    const Size small = Size(320, 568);

    void onScreen(WidgetTester tester, Finder f, String what) {
      final Rect r = tester.getRect(f);
      expect(r.left, greaterThanOrEqualTo(-0.5), reason: what);
      expect(r.right, lessThanOrEqualTo(small.width + 0.5), reason: what);
    }

    for (final (String name, ThemeData theme) in <(String, ThemeData)>[
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      testWidgets('denied card with two buttons, $name',
          (WidgetTester tester) async {
        final Md6Harness h = Md6Harness(tester);
        await h.start(
            openResult: CameraStatus.denied,
            theme: theme,
            logicalSize: small,
            textScale: 2.0);
        final Finder retry = find.byKey(const Key('cameraNoticeRetry'));
        await tester.scrollUntilVisible(retry, 80,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(tester.takeException(), isNull);
        onScreen(tester, retry, 'retry');
        onScreen(tester, find.byKey(const Key('cameraNoticeAction')), 'settings');
        await h.finish();
      });

      testWidgets('video warning card and low resolution notice, $name',
          (WidgetTester tester) async {
        final Md6Harness h = Md6Harness(tester);
        await h.start(
            theme: theme,
            logicalSize: small,
            textScale: 2.0,
            cameraFactory: (DateTime Function() now) =>
                _SizedStopFailsCamera(const Size(640, 480), now: now));
        await h.pressStart();
        expect(tester.takeException(), isNull);
        expect(recordLabel(tester), 'KAYIT');
        onScreen(tester, find.byKey(const Key('recordRow')), 'record row');
        await h.holdFinish();
        final Finder card = find.byKey(const Key('videoWarning'));
        await tester.scrollUntilVisible(card, 80,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(tester.takeException(), isNull);
        onScreen(tester, card, 'video warning');
        // Hit area of the close button (40 dp icon padded to 48 dp).
        final Finder close = find.descendant(
            of: card, matching: find.byType(IconButton));
        expect(tester.getSize(close).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(close).width, greaterThanOrEqualTo(48));
        final Finder notice = find.byKey(const Key('lowResolutionNotice'));
        await tester.scrollUntilVisible(notice, 80,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(tester.takeException(), isNull);
        onScreen(tester, notice, 'low resolution');
        await h.finish();
      });
    }

    testWidgets('KAYIT YOK row fits with a long title',
        (WidgetTester tester) async {
      final Md6Harness h = Md6Harness(tester);
      await h.start(
          failStart: true,
          task: TaskKind.integrated,
          logicalSize: small,
          textScale: 2.0);
      h.setup.setCalibration(
          CalibrationStatus(calibratedAt: h.now, hasStation: true));
      await tester.pump();
      await h.pressStart();
      expect(tester.takeException(), isNull);
      expect(recordLabel(tester), 'KAYIT YOK');
      onScreen(tester, find.byKey(const Key('recordRow')), 'record row');
      await h.holdFinish();
      await h.finish();
    });
  });

  testWidgets('camera card is a live region',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(openResult: CameraStatus.denied);
    bool live(Finder f) => tester
        .widgetList<Semantics>(
            find.ancestor(of: f, matching: find.byType(Semantics)))
        .any((Semantics s) => s.properties.liveRegion == true);
    expect(live(find.byKey(const Key('cameraNotice'))), isTrue);
    await h.finish();
  });
}

class _SizedStopFailsCamera extends StopFailsCamera {
  _SizedStopFailsCamera(this.size, {super.now});

  final Size size;

  @override
  Size? get videoSize => size;
}

/// Fake camera whose start fails with a platform-style error.
class _ThrowingCamera extends FakeCameraService {
  _ThrowingCamera({super.now});

  @override
  Future<void> startRecording({
    required void Function(CameraFrame frame) onFrame,
    required void Function(DateTime startedAt) onStarted,
  }) async {
    throw Exception('PlatformException(camera_error, native details)');
  }
}
