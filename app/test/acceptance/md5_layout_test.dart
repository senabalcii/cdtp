// MD-5 layout and accessibility: S2, S2b and S4 with system text x2.0 on a
// 320x568 dp phone (light / dark), 56 sp stopwatch, 48 dp tap targets.
// Layout tests load the real Roboto from the Flutter SDK (md4_harness.dart).
// Real-phone check: docs/test-plans/MD-5-manual.md.
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md4_harness.dart' show loadRoboto;
import 'md5_harness.dart';

const Size _small = Size(320, 568);

void main() {
  setUpAll(() async {
    await loadRoboto();
  });

  /// Scrolls [scrollable] to the end in steps, failing on any exception
  /// (e.g. RenderFlex overflow) on the way.
  Future<void> sweep(WidgetTester tester, Finder scrollable) async {
    final ScrollableState st = tester.state<ScrollableState>(scrollable);
    expect(tester.takeException(), isNull, reason: 'top');
    int guard = 0;
    while (st.position.pixels < st.position.maxScrollExtent && guard < 60) {
      await tester.drag(scrollable, const Offset(0, -120));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'at ${st.position.pixels}');
      guard++;
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull, reason: 'end');
  }

  void onScreen(WidgetTester tester, Finder f, String what) {
    final Rect r = tester.getRect(f);
    expect(r.left, greaterThanOrEqualTo(-0.5), reason: what);
    expect(r.right, lessThanOrEqualTo(_small.width + 0.5), reason: what);
    expect(r.bottom, lessThanOrEqualTo(_small.height + 0.5), reason: what);
  }

  for (final (String name, ThemeData theme) in <(String, ThemeData)>[
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    for (final (String state, CalibrationStatus cal, TaskKind? task) in <(String, CalibrationStatus, TaskKind?)>[
      ('no task, not calibrated', CalibrationStatus.none, null),
      ('Statik Denge + note', CalibrationStatus.none, TaskKind.staticBalance),
      ('Yönlendirme + direction', md5Full, TaskKind.guidance),
      ('Şarj, no station', md5NoStation, TaskKind.charging),
    ]) {
      testWidgets('MD-5 S2 $name, text x2.0 on 320x568: $state',
          (WidgetTester tester) async {
        final Md5Harness h = Md5Harness(tester);
        await h.start(
            theme: theme, logicalSize: _small, textScale: 2.0, calibration: cal);
        expect(tester.takeException(), isNull);
        if (task != null) {
          await h.tapCard(task);
          expect(tester.takeException(), isNull);
        }
        await sweep(tester, find.byType(Scrollable).first);
        onScreen(tester, find.byKey(const Key('startButton')), 'start button');
        await h.finish();
      });
    }

    for (final TaskKind kind in TaskKind.values) {
      testWidgets('MD-5 S2b $name, text x2.0 on 320x568: ${kind.name}',
          (WidgetTester tester) async {
        final Md5Harness h = Md5Harness(tester);
        await h.start(
            theme: theme,
            logicalSize: _small,
            textScale: 2.0,
            calibration: md5Full);
        await h.tapCard(kind);
        await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('criteriaLink')));
        await h.settle();
        expect(tester.takeException(), isNull);
        await sweep(
            tester,
            find.descendant(
                of: find.byKey(Key('criteriaList-${kind.name}')),
                matching: find.byType(Scrollable)));
        onScreen(tester, find.byKey(const Key('criteriaStartButton')).first,
            'S2b start');
        await h.finish();
      });
    }

    testWidgets('MD-5 S4 $name, text x2.0 on 320x568: G2, warning, link lost',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(
          theme: theme, logicalSize: _small, textScale: 2.0, calibration: md5Full);
      await h.tapCard(TaskKind.guidance);
      await h.chooseDirection('Geri');
      await h.pressStart();
      expect(find.byType(LiveTestScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      h.send(percent: 100, tilt: -12.3);
      await h.deliver();
      expect(tester.takeException(), isNull);
      onScreen(tester, find.byKey(const Key('finishButton')), 'finish button');
      final Finder list = find.descendant(
          of: find.byType(LiveTestScreen), matching: find.byType(Scrollable));
      await sweep(tester, list);
      // Link lost: the red banner joins the list.
      await tester.pump(const Duration(milliseconds: 2500));
      await h.deliver();
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pump();
      expect(find.byKey(const Key('linkLostBanner')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await sweep(tester, list);
      // The stopwatch is never shrunk below the 56 sp design size.
      final Finder clock = find.byKey(const Key('elapsed'));
      await tester.ensureVisible(clock);
      await tester.pump();
      expect(tester.getRect(clock).height / tester.getSize(clock).height *
              tester.widget<Text>(clock).style!.fontSize! *
              2.0,
          greaterThanOrEqualTo(56));
      await h.finish();
    });
  }

  testWidgets('MD-5 S4: stopwatch drawn at full 56 sp on 320 dp, text x1.0',
      (WidgetTester tester) async {
    final Md5Harness h = Md5Harness(tester);
    await h.start(logicalSize: _small);
    await h.tapCard(TaskKind.staticBalance);
    await h.pressStart();
    final Finder clock = find.byKey(const Key('elapsed'));
    expect(tester.widget<Text>(clock).style!.fontSize, greaterThanOrEqualTo(56));
    expect(tester.getRect(clock).height / tester.getSize(clock).height,
        greaterThanOrEqualTo(0.99), reason: 'FittedBox must not shrink it');
    await h.finish();
  });

  group('MD-5 tap targets (Android 48 dp guideline)', () {
    testWidgets('S2 with Yönlendirme selected', (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      final SemanticsHandle sh = tester.ensureSemantics();
      await h.tapCard(TaskKind.guidance);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      sh.dispose();
      await h.finish();
    });

    testWidgets('S2b', (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      final SemanticsHandle sh = tester.ensureSemantics();
      await h.tapCard(TaskKind.guidance);
      await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('criteriaLink')));
      await h.settle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      sh.dispose();
      await h.finish();
    });

    testWidgets('S4', (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      final SemanticsHandle sh = tester.ensureSemantics();
      await h.tapCard(TaskKind.staticBalance);
      await h.pressStart();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      sh.dispose();
      await h.finish();
    });
  });
}
