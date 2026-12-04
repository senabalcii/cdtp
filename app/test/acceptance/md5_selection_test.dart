// MD-5 criteria K1 (four tasks with their pass metric), K2 (start disabled
// with a reason while the robot is not connected), K6 (expected direction
// for Robot Yönlendirmesi, written to the run) and K8 (without calibration
// only Statik Denge can start).
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md5_harness.dart';

/// "0,80 – 1,20 m" and "0,80–1,20 m" are the same text for the user.
String _norm(String s) => s.replaceAll(' – ', '–');

void main() {
  group('MD-5 K1: task list', () {
    testWidgets('S2 shows the four tasks with the pass metric of the design',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      const Map<TaskKind, (String, String)> expected =
          <TaskKind, (String, String)>{
        TaskKind.staticBalance: ('Statik Denge', '≥ 30 s düşmeden dengede'),
        TaskKind.guidance: (
          'Robot Yönlendirmesi',
          'Yön doğru · 0,80–1,20 m · sonra ≥ 3 s dur'
        ),
        TaskKind.charging: (
          'Şarj Etme',
          'İstasyona varıştan sonra şarj ≤ 5 s'
        ),
        TaskKind.integrated: (
          'Bütünleşik Görev',
          'Hedefte 5 s bekle · istasyona yerleş · şarj ≤ 5 s'
        ),
      };
      double lastTop = -1;
      for (final TaskKind kind in TaskKind.values) {
        final Finder card = find.byKey(Key('taskCard-${kind.name}'));
        await tester.ensureVisible(card);
        await tester.pump();
        expect(
            find.descendant(of: card, matching: find.text(expected[kind]!.$1)),
            findsOneWidget,
            reason: kind.name);
        final String summary = tester
            .widget<Text>(find.descendant(
                of: card, matching: find.byKey(Key('passSummary-${kind.name}'))))
            .data!;
        expect(_norm(summary), expected[kind]!.$2, reason: kind.name);
        // Cards follow the G1–G4 order (positions in list coordinates).
        final double top = tester.getTopLeft(card).dy +
            tester
                .state<ScrollableState>(find.byType(Scrollable).first)
                .position
                .pixels;
        expect(top, greaterThan(lastTop), reason: '${kind.name} order');
        lastTop = top;
      }
      await h.finish();
    });

    testWidgets('selection is single choice', (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      final SemanticsHandle sh = tester.ensureSemantics();
      await h.tapCard(TaskKind.charging);
      await h.tapCard(TaskKind.staticBalance);
      expect(h.setup.task, TaskKind.staticBalance);
      int selected = 0;
      for (final TaskKind kind in TaskKind.values) {
        final Finder card = find.byKey(Key('taskCard-${kind.name}'));
        await tester.ensureVisible(card);
        await tester.pump();
        if (isSemantics(isSelected: true)
            .matches(tester.getSemantics(card), <dynamic, dynamic>{})) {
          selected++;
        }
      }
      expect(selected, 1);
      sh.dispose();
      await h.finish();
    });
  });

  group('MD-5 K2: start needs a connected robot', () {
    testWidgets('never connected: disabled, "Robot bağlı değil"',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(connect: false);
      await h.tapCard(TaskKind.staticBalance);
      expect(h.enabled(), isFalse);
      expect(h.reason(), 'Robot bağlı değil');
      await h.finish();
    });

    testWidgets('socket open but no telemetry yet: disabled',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(telemetry: false);
      await h.tapCard(TaskKind.staticBalance);
      expect(h.enabled(), isFalse);
      expect(h.reason(), 'Robot bağlı değil');
      await h.finish();
    });

    testWidgets('connected → enabled; link lost (> 2 s) → disabled; '
        'back → enabled', (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.staticBalance);
      expect(h.enabled(), isTrue);
      expect(h.reason(), isNull);

      await tester.pump(const Duration(milliseconds: 2300));
      await h.deliver();
      expect(h.enabled(), isFalse);
      expect(h.reason(), 'Robot bağlı değil');
      // A tap on the disabled button does nothing.
      await tester.tap(find.text('Testi Başlat'), warnIfMissed: false);
      await h.settle();
      expect(find.byType(LiveTestScreen), findsNothing);
      expect(h.recorder.starts, isEmpty);

      h.send();
      await h.deliver();
      expect(h.enabled(), isTrue);
      await h.finish();
    });

    testWidgets('S2b start is disabled with the same reason',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(connect: false);
      await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('criteriaLink')));
      await h.settle();
      expect(h.enabled('criteriaStartButton'), isFalse);
      expect(h.reason('criteriaStartButton'), 'Robot bağlı değil');
      await h.finish();
    });
  });

  group('MD-5 K8: calibration gate', () {
    testWidgets('no calibration: only Statik Denge can start',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      expect(find.textContaining('Kalibre edilmedi'), findsOneWidget);
      await h.tapCard(TaskKind.staticBalance);
      expect(h.enabled(), isTrue);
      expect(find.byKey(const Key('balanceNoCalibrationNote')), findsOneWidget);
      for (final TaskKind kind in <TaskKind>[
        TaskKind.guidance,
        TaskKind.charging,
        TaskKind.integrated,
      ]) {
        await h.tapCard(kind);
        if (kind == TaskKind.guidance) {
          // Even with a direction chosen, calibration is still missing.
          await h.chooseDirection('İleri');
        }
        expect(h.enabled(), isFalse, reason: kind.name);
        expect(h.reason(), 'Kalibrasyon gerekli', reason: kind.name);
      }
      await h.finish();
    });

    testWidgets('calibrated without station point: G3 and G4 blocked',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5NoStation);
      expect(find.textContaining('Hazır'), findsOneWidget);
      for (final TaskKind kind in <TaskKind>[
        TaskKind.charging,
        TaskKind.integrated,
      ]) {
        await h.tapCard(kind);
        expect(h.enabled(), isFalse, reason: kind.name);
        expect(h.reason(), contains('istasyon'), reason: kind.name);
      }
      await h.tapCard(TaskKind.staticBalance);
      expect(h.enabled(), isTrue);
      expect(find.byKey(const Key('balanceNoCalibrationNote')), findsNothing);
      await h.finish();
    });

    testWidgets('full calibration: all four tasks can start',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      for (final TaskKind kind in TaskKind.values) {
        await h.tapCard(kind);
        if (kind == TaskKind.guidance) {
          await h.chooseDirection('Geri');
        }
        expect(h.enabled(), isTrue, reason: kind.name);
      }
      await h.finish();
    });

    testWidgets('calibration arriving later (MD-7) unblocks the start',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await h.tapCard(TaskKind.charging);
      expect(h.enabled(), isFalse);
      h.setup.setCalibration(md5Full);
      await tester.pump();
      expect(h.enabled(), isTrue);
      await h.finish();
    });
  });

  group('MD-5 K6: expected direction (Robot Yönlendirmesi)', () {
    testWidgets('no default; start needs a direction',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      expect(find.byKey(const Key('directionSelector')), findsNothing);
      await h.tapCard(TaskKind.guidance);
      expect(find.byKey(const Key('directionSelector')), findsOneWidget);
      final SegmentedButton<ExpectedDirection> sb = tester
          .widget<SegmentedButton<ExpectedDirection>>(
              find.byKey(const Key('directionSelector')));
      expect(sb.selected, isEmpty);
      expect(h.enabled(), isFalse);
      expect(h.reason(), 'Beklenen yönü seçin');
      await h.finish();
    });

    for (final (String label, ExpectedDirection dir) in <(String, ExpectedDirection)>[
      ('İleri', ExpectedDirection.forward),
      ('Geri', ExpectedDirection.backward),
    ]) {
      testWidgets('$label is written to the run and shown on S4',
          (WidgetTester tester) async {
        final Md5Harness h = Md5Harness(tester);
        await h.start(calibration: md5Full);
        await h.tapCard(TaskKind.guidance);
        await h.chooseDirection(label);
        await h.pressStart();
        expect(h.recorder.starts.single.$1.direction, dir);
        expect(h.text('testTitle'), 'Robot Yönlendirmesi · $label');
        await h.hold(const Duration(milliseconds: 1100));
        await h.settle();
        expect(h.recorder.stops.single.$1.direction, dir);
        expect(h.recorder.stops.single.$1.task, TaskKind.guidance);
        await h.finish();
      });
    }

    testWidgets('other tasks carry no direction even if one was chosen',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      await h.tapCard(TaskKind.guidance);
      await h.chooseDirection('Geri');
      await h.tapCard(TaskKind.staticBalance);
      expect(find.byKey(const Key('directionSelector')), findsNothing);
      await h.pressStart();
      expect(h.recorder.starts.single.$1.direction, isNull);
      expect(h.text('testTitle'), 'Statik Denge');
      await h.finish();
    });

    testWidgets('direction chosen on S2b is the one on S2',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      await h.tapCard(TaskKind.guidance);
      await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('criteriaLink')));
      await h.settle();
      await h.chooseDirection('Geri');
      expect(h.setup.direction, ExpectedDirection.backward);
      await tester.pageBack();
      await h.settle();
      final SegmentedButton<ExpectedDirection> sb = tester
          .widget<SegmentedButton<ExpectedDirection>>(
              find.byKey(const Key('directionSelector')));
      expect(sb.selected, <ExpectedDirection>{ExpectedDirection.backward});
      await h.finish();
    });
  });
}
