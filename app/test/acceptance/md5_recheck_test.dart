// MD-5 re-check after the review fixes (d362983): Z1 screen kept on during
// S4, floating result snack bar (Ö3), G2 direction reset (Ö4), TestRun
// direction guard (Ö6), hold label and multi-touch (Ö13).
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md4_harness.dart' show loadRoboto;
import 'md5_harness.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
  });

  group('MD-5 Z1: screen stays on during S4', () {
    testWidgets('on when S4 opens, off when it closes, again for the next test',
        (WidgetTester tester) async {
      final FakeScreenAwake awake = FakeScreenAwake();
      final Md5Harness h = Md5Harness(tester);
      await h.start(screenAwake: awake);
      await h.tapCard(TaskKind.staticBalance);
      expect(awake.calls, isEmpty, reason: 'S2 does not keep the screen on');
      await h.pressStart();
      expect(awake.calls, <String>['on']);
      // Stays on for a long test; no extra calls.
      await h.runFor(const Duration(seconds: 90));
      expect(awake.calls, <String>['on']);
      await h.hold(const Duration(milliseconds: 1100));
      await h.settle();
      expect(awake.calls, <String>['on', 'off']);
      await h.runFor(const Duration(seconds: 1));
      await h.pressStart();
      expect(awake.calls, <String>['on', 'off', 'on']);
      await h.finish();
      expect(awake.calls, <String>['on', 'off', 'on', 'off'],
          reason: 'released when the screens are torn down mid-test');
    });

    testWidgets('kept on while the link is lost during the test',
        (WidgetTester tester) async {
      final FakeScreenAwake awake = FakeScreenAwake();
      final Md5Harness h = Md5Harness(tester);
      await h.start(screenAwake: awake);
      await h.tapCard(TaskKind.staticBalance);
      await h.pressStart();
      await tester.pump(const Duration(seconds: 5));
      await h.deliver();
      expect(find.byKey(const Key('linkLostBanner')), findsOneWidget);
      expect(awake.calls, <String>['on']);
      await h.finish();
    });

    testWidgets('the real plugin call does not break S4 in tests',
        (WidgetTester tester) async {
      // Default DashboardScreen wiring (WakelockScreenAwake, no plugin here).
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.staticBalance);
      await h.pressStart();
      expect(find.byType(LiveTestScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.finish();
    });
  });

  group('MD-5 Ö3: result snack bar does not cover Testi Başlat', () {
    for (final (Size size, double scale) in <(Size, double)>[
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 2.0),
    ]) {
      testWidgets(
          '${size.width.toInt()}x${size.height.toInt()}, text x$scale',
          (WidgetTester tester) async {
        final Md5Harness h = Md5Harness(tester);
        await h.start(logicalSize: size, textScale: scale);
        await h.tapCard(TaskKind.staticBalance);
        await h.pressStart();
        await h.runFor(const Duration(seconds: 1));
        await h.hold(const Duration(milliseconds: 1100));
        await h.settle();
        // Robot still connected: no reason line under the button.
        h.send();
        await h.deliver();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(h.reason(), isNull);
        final Finder snack = find.byKey(const Key('testFinishedSnack'));
        expect(snack, findsOneWidget);
        final Finder button = find.descendant(
            of: find.byKey(const Key('startButton')),
            matching: find.byType(FilledButton));
        // The SnackBar widget's own box includes its margin; measure the
        // visible text (+ 16 dp for the bar's inner padding) instead.
        final Finder text = find.descendant(
            of: snack, matching: find.textContaining('Test bitti'));
        expect(tester.getRect(text).bottom + 16,
            lessThanOrEqualTo(tester.getRect(button).top + 0.5));
        // A new test can start at once, while the snack bar is shown.
        await tester.tap(button);
        await h.settle();
        expect(find.byType(LiveTestScreen), findsOneWidget);
        expect(h.recorder.starts, hasLength(2));
        await h.finish();
      });
    }
  });

  group('MD-5 Ö4: G2 direction is chosen again for every test', () {
    testWidgets('after a G2 test the next one needs a direction',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      await h.tapCard(TaskKind.guidance);
      await h.chooseDirection('Geri');
      await h.pressStart();
      expect(h.recorder.starts.single.$1.direction, ExpectedDirection.backward);
      expect(h.text('testTitle'), 'Robot Yönlendirmesi · Geri',
          reason: 'the running test keeps its direction');
      await h.runFor(const Duration(seconds: 2));
      await h.hold(const Duration(milliseconds: 1100));
      await h.settle();
      expect(h.recorder.stops.single.$1.direction, ExpectedDirection.backward);
      expect(h.enabled(), isFalse);
      expect(h.reason(), 'Beklenen yönü seçin');
      await h.chooseDirection('İleri');
      expect(h.enabled(), isTrue);
      await h.finish();
    });
  });

  group('MD-5 Ö6: TestRun direction guard', () {
    test('G2 without direction and G1 with direction are rejected', () {
      final DateTime t = DateTime(2026, 11, 30, 10);
      expect(
          () => TestRun(
              task: TaskKind.guidance, startedAt: t, calibrated: true),
          throwsArgumentError);
      expect(
          () => TestRun(
              task: TaskKind.staticBalance,
              startedAt: t,
              calibrated: false,
              direction: ExpectedDirection.forward),
          throwsArgumentError);
      expect(
          TestRun(
                  task: TaskKind.guidance,
                  startedAt: t,
                  calibrated: true,
                  direction: ExpectedDirection.backward)
              .finish(t.add(const Duration(seconds: 4)))
              .direction,
          ExpectedDirection.backward);
    });
  });

  group('MD-5 Ö13: hold button', () {
    testWidgets('label reads 1 saniye', (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.staticBalance);
      await h.pressStart();
      final SemanticsHandle sh = tester.ensureSemantics();
      await tester.pump();
      final SemanticsData data = tester
          .getSemantics(find.byKey(const Key('finishButton')))
          .getSemanticsData();
      expect(data.label, 'Testi Bitir, bitirmek için 1 saniye basılı tutun');
      sh.dispose();
      await h.finish();
    });

    testWidgets('second finger does not restart; lifting one keeps the hold',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.staticBalance);
      await h.pressStart();
      final Offset c = tester.getCenter(find.byKey(const Key('finishButton')));
      final TestGesture a = await tester.startGesture(c, pointer: 7);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final TestGesture b =
          await tester.startGesture(c + const Offset(30, 0), pointer: 8);
      await tester.pump(const Duration(milliseconds: 200));
      await a.up();
      await tester.pump(const Duration(milliseconds: 250));
      // 0,95 s since the first touch: not yet.
      expect(h.recorder.stops, isEmpty);
      await tester.pump(const Duration(milliseconds: 100));
      await b.up();
      await h.settle();
      expect(find.byType(LiveTestScreen), findsNothing,
          reason: '1 s of continuous touch finishes');
      expect(h.recorder.stops, hasLength(1));
      await h.finish();
    });

    testWidgets('all fingers up resets the bar', (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.staticBalance);
      await h.pressStart();
      final Offset c = tester.getCenter(find.byKey(const Key('finishButton')));
      final TestGesture a = await tester.startGesture(c, pointer: 7);
      final TestGesture b =
          await tester.startGesture(c + const Offset(30, 0), pointer: 8);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await a.up();
      await b.up();
      await tester.pump();
      expect(
          tester
              .widget<FractionallySizedBox>(
                  find.byKey(const Key('finishProgress')))
              .widthFactor,
          0);
      await h.hold(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(LiveTestScreen), findsOneWidget);
      await h.finish();
    });
  });
}
