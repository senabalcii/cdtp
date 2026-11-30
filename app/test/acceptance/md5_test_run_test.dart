// MD-5 criteria K3 (start time stamp and recording start), K4 (stopwatch
// with 0,1 s resolution, live battery / tilt, camera preview area) and K5
// ("Testi Bitir" protected against accidental presses), plus edge cases:
// link loss during the test, double start / finish, timers after the end.
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:cdtp_app/features/test_run/test_session_controller.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md5_harness.dart';

void main() {
  Future<Md5Harness> running(WidgetTester tester,
      {TaskKind task = TaskKind.staticBalance}) async {
    final Md5Harness h = Md5Harness(tester);
    await h.start(calibration: md5Full);
    await h.tapCard(task);
    if (task == TaskKind.guidance) {
      await h.chooseDirection('İleri');
    }
    await h.pressStart();
    expect(find.byType(LiveTestScreen), findsOneWidget);
    return h;
  }

  group('MD-5 K3: start time stamp and recording', () {
    testWidgets('time stamp = press time; recorder started once, at once, '
        'with the same run', (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.staticBalance);
      final DateTime pressed = await h.pressStart();
      expect(h.recorder.starts, hasLength(1));
      final (TestRun run, DateTime calledAt) = h.recorder.starts.single;
      expect(run.startedAt, pressed);
      expect(calledAt, pressed, reason: 'recording starts with the press');
      expect(run.isRunning, isTrue);
      expect(run.task, TaskKind.staticBalance);
      expect(run.calibrated, isFalse);
      await h.finish();
    });

    testWidgets('calibration state at start is kept in the run',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester, task: TaskKind.charging);
      expect(h.recorder.starts.single.$1.calibrated, isTrue);
      expect(h.recorder.starts.single.$1.task, TaskKind.charging);
      await h.finish();
    });

    testWidgets('double tap on start opens one test only',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.staticBalance);
      final Finder start = find.descendant(
          of: find.byKey(const Key('startButton')),
          matching: find.byType(FilledButton));
      await tester.tap(start);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(start, warnIfMissed: false);
      await h.settle();
      expect(tester.takeException(), isNull);
      expect(find.byType(LiveTestScreen), findsOneWidget);
      expect(h.recorder.starts, hasLength(1));
      await h.finish();
    });
  });

  group('MD-5 K4: stopwatch and live values on S4', () {
    testWidgets('stopwatch steps by 0,1 s and matches the elapsed time',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.staticBalance);
      final DateTime t0 = h.now;
      await tester.tap(find.text('Testi Başlat'));
      // The new route is built offstage in its first frame.
      await tester.pump();
      await tester.pump();
      expect(h.elapsed, '00:00.0');
      final Set<String> seen = <String>{};
      for (int i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final String shown = h.elapsed;
        expect(shown, md5Clock(h.now.difference(t0)), reason: 'step $i');
        seen.add(shown);
      }
      expect(seen, hasLength(25), reason: 'a new tenth every 0,1 s');
      // Never ahead of real time (truncated, not rounded).
      await tester.pump(const Duration(milliseconds: 99));
      expect(h.elapsed, '00:02.5');
      await h.finish();
    });

    testWidgets('minutes roll over; 300 s (G4 time-out) reads 05:00',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      final DateTime t0 = h.recorder.starts.single.$1.startedAt;
      await h.runFor(const Duration(seconds: 65));
      expect(h.elapsed, md5Clock(h.now.difference(t0)));
      expect(h.elapsed, startsWith('01:05'));
      await h.runFor(const Duration(seconds: 235));
      expect(h.elapsed, startsWith('05:00'));
      expect(find.byKey(const Key('linkLostBanner')), findsNothing);
      await h.finish();
    });

    testWidgets('live battery and tilt follow telemetry on S4',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      expect(h.text('liveBattery'), '82 %');
      expect(h.text('liveTilt'), '-1,8°');
      h.send(percent: 64, tilt: -12.3);
      await h.deliver();
      expect(h.text('liveBattery'), '64 %');
      expect(h.text('liveTilt'), '-12,3°');
      expect(h.text('liveLink'), isNot('Koptu'));
      await h.finish();
    });

    testWidgets('S4 has the record row and the camera preview area (MD-6)',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      expect(find.text('KAYIT'), findsOneWidget);
      expect(find.byKey(const Key('cameraPreview')), findsOneWidget);
      expect(tester.getSize(find.byKey(const Key('cameraPreview'))).height,
          greaterThanOrEqualTo(200));
      await h.finish();
    });
  });

  group('MD-5 K5: protected "Testi Bitir"', () {
    testWidgets('tap and 0,95 s hold do not finish; 1 s hold finishes',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      await tester.tap(find.byKey(const Key('finishButton')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LiveTestScreen), findsOneWidget);

      await h.hold(const Duration(milliseconds: 950));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LiveTestScreen), findsOneWidget);
      expect(h.recorder.stops, isEmpty);

      final DateTime before = h.now;
      // Completes on the first frame after 1,0 s (strictly greater).
      await h.hold(const Duration(milliseconds: 1020));
      await h.settle();
      expect(find.byType(LiveTestScreen), findsNothing);
      expect(h.recorder.stops, hasLength(1));
      final TestRun done = h.recorder.stops.single.$1;
      expect(done.isRunning, isFalse);
      expect(done.endedAt!.isBefore(before), isFalse);
      expect(find.byKey(const Key('testFinishedSnack')), findsOneWidget);
      await h.finish();
    });

    testWidgets('two short holds do not add up', (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      await h.hold(const Duration(milliseconds: 600));
      await h.hold(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(LiveTestScreen), findsOneWidget);
      await h.finish();
    });

    testWidgets('holding on after the end finishes only once',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      await h.hold(const Duration(seconds: 3));
      await h.settle();
      expect(h.recorder.stops, hasLength(1));
      expect(find.byType(LiveTestScreen), findsNothing);
      await h.finish();
    });

    testWidgets('back (maybePop) does not leave S4',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      final NavigatorState nav = tester.state(find.byType(Navigator));
      await nav.maybePop();
      await h.settle();
      expect(find.byType(LiveTestScreen), findsOneWidget);
      expect(h.recorder.stops, isEmpty);
      await h.finish();
    });

    testWidgets('screen reader: labelled, long press action finishes',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      final SemanticsHandle sh = tester.ensureSemantics();
      await tester.pump();
      final SemanticsNode node =
          tester.getSemantics(find.byKey(const Key('finishButton')));
      final SemanticsData data = node.getSemanticsData();
      expect(data.label, contains('Testi Bitir'));
      expect(data.label, contains('basılı'));
      expect(data.hasAction(SemanticsAction.longPress), isTrue);
      expect(data.hasAction(SemanticsAction.tap), isFalse,
          reason: 'a plain tap must not finish');
      node.owner!.performAction(node.id, SemanticsAction.longPress);
      await h.settle();
      expect(find.byType(LiveTestScreen), findsNothing);
      expect(h.recorder.stops, hasLength(1));
      sh.dispose();
      await h.finish();
    });
  });

  group('MD-5 edge cases', () {
    testWidgets('link lost during the test: banner, stopwatch runs, '
        'finish still works', (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      final DateTime t0 = h.recorder.starts.single.$1.startedAt;
      await tester.pump(const Duration(milliseconds: 2500));
      await h.deliver();
      expect(find.byKey(const Key('linkLostBanner')), findsOneWidget);
      expect(h.text('liveLink'), 'Koptu');
      expect(h.elapsed, md5Clock(h.now.difference(t0)));
      // Robot comes back: banner goes away, the test went on.
      h.send();
      await h.deliver();
      expect(find.byKey(const Key('linkLostBanner')), findsNothing);
      expect(find.byType(LiveTestScreen), findsOneWidget);
      // Lost again, then finished while lost.
      await tester.pump(const Duration(milliseconds: 2500));
      await h.deliver();
      expect(find.byKey(const Key('linkLostBanner')), findsOneWidget);
      await h.hold(const Duration(milliseconds: 1100));
      await h.settle();
      expect(find.byType(LiveTestScreen), findsNothing);
      expect(h.recorder.stops, hasLength(1));
      expect(h.enabled(), isFalse);
      expect(h.reason(), 'Robot bağlı değil');
      await h.finish();
    });

    testWidgets('a second test starts from 00:00.0 with a new time stamp',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      await h.runFor(const Duration(seconds: 3));
      await h.hold(const Duration(milliseconds: 1100));
      await h.settle();
      // Wait for the result snack bar to go away (it covers the button).
      await h.runFor(const Duration(seconds: 6));
      await tester.tap(find.text('Testi Başlat'));
      await tester.pump();
      await tester.pump();
      expect(h.elapsed, '00:00.0');
      await h.settle();
      expect(h.recorder.starts, hasLength(2));
      expect(h.recorder.starts[1].$1.startedAt,
          isNot(h.recorder.starts[0].$1.startedAt));
      await h.finish();
    });

    testWidgets('session: no ticks after finish; finish twice keeps the end',
        (WidgetTester tester) async {
      DateTime t = DateTime(2026, 11, 30, 10);
      final TestSessionController s = TestSessionController(now: () => t);
      int notes = 0;
      s.addListener(() => notes++);
      s.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      for (int i = 0; i < 10; i++) {
        t = t.add(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(notes, greaterThanOrEqualTo(10));
      final TestRun a = s.finish()!;
      t = t.add(const Duration(seconds: 5));
      final TestRun b = s.finish()!;
      expect(b.endedAt, a.endedAt);
      expect(s.elapsed, const Duration(seconds: 1));
      final int after = notes;
      await tester.pump(const Duration(seconds: 2));
      expect(notes, after, reason: 'ticker stopped');
      s.dispose();
    });

    testWidgets('session disposed while running leaves no timer',
        (WidgetTester tester) async {
      final TestSessionController s = TestSessionController();
      s.start(task: TaskKind.staticBalance, calibration: CalibrationStatus.none);
      await tester.pump(const Duration(milliseconds: 300));
      s.dispose();
      await tester.pump(const Duration(seconds: 1));
      // testWidgets fails on its own if a timer is still pending here.
    });

    testWidgets('leaving S2 (app closes the screen) during a test is safe',
        (WidgetTester tester) async {
      final Md5Harness h = await running(tester);
      await tester.pump(const Duration(milliseconds: 500));
      await h.finish();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  });
}
