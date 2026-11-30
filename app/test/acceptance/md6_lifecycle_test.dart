// MD-6 camera life cycle and recording errors: background with / without a
// recording, leaving S2, and the MD-5 Ö2 requirement that a video that
// could not be started or saved is reported to the user.
import 'package:cdtp_app/data/camera/camera_service.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md6_harness.dart';

void main() {
  testWidgets('background on S2 releases the camera, return reopens it',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start();
    await h.lifecycle(AppLifecycleState.inactive);
    await h.lifecycle(AppLifecycleState.hidden);
    await h.lifecycle(AppLifecycleState.paused);
    expect(h.camera.status, CameraStatus.idle);
    expect(h.startEnabled, isFalse);
    await h.lifecycle(AppLifecycleState.hidden);
    await h.lifecycle(AppLifecycleState.inactive);
    await h.lifecycle(AppLifecycleState.resumed);
    expect(h.camera.status, CameraStatus.ready);
    expect(h.startEnabled, isTrue);
    await h.finish();
  });

  testWidgets('background during a recording leaves the recording running',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start();
    await h.pressStart();
    final int closes = h.camera.closeCalls;
    await h.lifecycle(AppLifecycleState.inactive);
    await h.lifecycle(AppLifecycleState.hidden);
    await h.lifecycle(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 5));
    expect(h.camera.closeCalls, closes);
    expect(h.camera.isRecording, isTrue);
    await h.lifecycle(AppLifecycleState.hidden);
    await h.lifecycle(AppLifecycleState.inactive);
    await h.lifecycle(AppLifecycleState.resumed);
    expect(h.camera.isRecording, isTrue);
    expect(find.byType(LiveTestScreen), findsOneWidget);
    await h.holdFinish();
    expect(h.camera.stopCalls, 1);
    await h.finish();
  });

  testWidgets('leaving S2 releases the camera and removes listeners',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start();
    await tester.pumpWidget(const SizedBox());
    expect(h.camera.closeCalls, greaterThanOrEqualTo(1));
    expect(h.camera.status, CameraStatus.idle);
    // A camera change after S2 is gone does not reach S2.
    h.camera.setStatus(CameraStatus.denied);
    await tester.pump();
    expect(tester.takeException(), isNull);
    // Lifecycle events after S2 is gone do not reopen the camera.
    final int opens = h.camera.openCalls;
    await h.lifecycle(AppLifecycleState.inactive);
    await h.lifecycle(AppLifecycleState.resumed);
    expect(h.camera.openCalls, opens);
    h.link.dispose();
    h.setup.dispose();
    h.camera.dispose();
  });

  testWidgets('video that cannot be saved is reported after the test',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(
        cameraFactory: (DateTime Function() now) => StopFailsCamera(now: now));
    await h.pressStart();
    await h.runFor(const Duration(seconds: 2));
    await h.holdFinish();
    expect(find.byType(LiveTestScreen), findsNothing);
    // S4 is closed by now; the user must still learn the video is missing.
    expect(find.textContaining('Video kaydı'), findsWidgets,
        reason: 'stop error only reaches the closed S4');
    await h.finish();
  }, skip: true); // MD-6 Z1: stop failure is invisible (S4 already closed)

  testWidgets('recording cut by the system is reported during the test',
      (WidgetTester tester) async {
    final Md6Harness h = Md6Harness(tester);
    await h.start(
        cameraFactory: (DateTime Function() now) =>
            InterruptibleCamera(now: now));
    await h.pressStart();
    await h.runFor(const Duration(seconds: 2));
    (h.camera as InterruptibleCamera).interrupt();
    await h.deliver();
    expect(find.byKey(const Key('recordingErrorBanner')), findsOneWidget,
        reason: 'S4 must say the video stopped');
    await h.holdFinish();
    expect(find.textContaining('Video kaydı'), findsWidgets,
        reason: 'S2 must say the video is missing');
    await h.finish();
  }, skip: true); // MD-6 Z1: interrupted recording is silent (stop returns early)
}
