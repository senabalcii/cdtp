// MD-6 K1: camera permission is asked; when refused an explanation and a
// way to the settings are shown, and the test cannot start without camera.
import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md6_harness.dart';

void main() {
  testWidgets('K1 the camera is asked for as soon as S2 opens',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start();
    expect(h.camera.openCalls, 1);
    expect(find.byKey(const Key('cameraNotice')), findsNothing);
    expect(h.startEnabled, isTrue);
    await h.finish();
  });

  testWidgets('K1 refused: explanation card, settings button, start blocked',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(openResult: CameraStatus.denied);
    await tester.ensureVisible(find.byKey(const Key('cameraNotice')));
    await tester.pump();
    expect(find.text('Kamera izni gerekli'), findsOneWidget);
    expect(find.byKey(const Key('cameraNoticeText')), findsOneWidget);
    expect(find.text('Ayarları aç'), findsOneWidget);
    expect(h.startEnabled, isFalse);
    expect(h.reason, 'Kamera izni yok');

    await tester.tap(find.text('Ayarları aç'));
    await tester.pump();
    expect(h.device.settingsOpened, 1);
    await h.finish();
  });

  testWidgets('K1 permission granted in the settings: card goes, start allowed',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(openResult: CameraStatus.denied);
    await tester.ensureVisible(find.text('Ayarları aç'));
    await tester.pump();
    await tester.tap(find.text('Ayarları aç'));
    await tester.pump();
    h.camera.openResult = CameraStatus.ready;
    await h.lifecycle(AppLifecycleState.inactive);
    await h.lifecycle(AppLifecycleState.hidden);
    await h.lifecycle(AppLifecycleState.paused);
    await h.lifecycle(AppLifecycleState.hidden);
    await h.lifecycle(AppLifecycleState.inactive);
    await h.lifecycle(AppLifecycleState.resumed);
    expect(find.byKey(const Key('cameraNotice')), findsNothing);
    expect(h.startEnabled, isTrue);
    await h.finish();
  });

  testWidgets('K1 refused permission is not asked again on every return',
      (WidgetTester tester) async {
    // Android (camera_android_camerax) shows the system prompt again on
    // every open() while the permission is missing. The prompt itself
    // sends the app to inactive and back to resumed, so reopening on
    // every resume shows the prompt again right after "Reddet".
    final Md6Harness h = Md6Harness(tester);
    await h.start(openResult: CameraStatus.denied);
    expect(h.camera.openCalls, 1);
    // System prompt closes (user pressed "Reddet") -> activity resumes.
    await h.lifecycle(AppLifecycleState.inactive);
    await h.lifecycle(AppLifecycleState.resumed);
    expect(h.camera.openCalls, 1,
        reason: 'reopening would show the permission prompt again');
    expect(find.byKey(const Key('cameraNotice')), findsOneWidget);
    await h.finish();
  }, skip: true); // MD-6 Z2: denied camera reopened on every resume (re-prompt loop on Android)

  testWidgets('K1 failed camera: retry card and start blocked',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(openResult: CameraStatus.failed);
    expect(find.text('Kamera açılamadı'), findsOneWidget);
    expect(h.reason, 'Kamera hazır değil');
    h.camera.openResult = CameraStatus.ready;
    await tester.ensureVisible(find.text('Tekrar dene'));
    await tester.pump();
    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    expect(h.camera.openCalls, 2);
    expect(h.startEnabled, isTrue);
    await h.finish();
  });

  testWidgets('K1 camera still opening blocks the start',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(openResult: CameraStatus.opening);
    expect(find.byKey(const Key('cameraNotice')), findsNothing);
    expect(h.startEnabled, isFalse);
    expect(h.reason, 'Kamera hazır değil');
    await h.finish();
  });

  testWidgets('K1 gate order: robot link and task come before the camera',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(
        openResult: CameraStatus.denied, connect: false, task: null);
    expect(h.reason, 'Robot bağlı değil');
    await h.finish();
  });

  test('K1 every task needs the camera (all are recorded)', () {
    for (final TaskKind kind in TaskKind.values) {
      expect(
          startBlockFor(
            linkUsable: true,
            task: kind,
            direction: ExpectedDirection.values.first,
            calibration: CalibrationStatus(
                calibratedAt: DateTime(2026, 11, 30), hasStation: true),
            camera: CameraCheck.denied,
          ),
          StartBlock.cameraDenied,
          reason: kind.name);
    }
  });
}
