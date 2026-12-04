// MD-5 criterion K7: S2b shows the selected task's criteria, thresholds,
// sources and tags, read from spec_config.dart. Expected values are taken
// from docs/task-criteria.md v2.4, independently of the app catalog.
import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/tasks/task_catalog.dart';
import 'package:cdtp_app/features/tasks/task_criteria_screen.dart';
import 'package:cdtp_app/features/test_run/live_test_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'md5_harness.dart';

/// One expected criterion: name, threshold, tag label.
typedef _C = (String, String, String);

const String _s = 'ŞARTNAME';
const String _u = 'UYGULAMA';

class _Expected {
  const _Expected(this.title, this.specRef, this.criteria, this.timeout);
  final String title;
  final String specRef;
  final List<_C> criteria;
  final String timeout;
}

const Map<TaskKind, _Expected> _doc = <TaskKind, _Expected>{
  TaskKind.staticBalance: _Expected('Statik Denge', 'Modül A · Ö1-1',
      <_C>[('Düşmeden geçen süre', '0 – 30 s düşme yok', _s)], '32 s'),
  TaskKind.guidance: _Expected(
      'Robot Yönlendirmesi',
      'Modül B · Ö1-2, Ö1-3',
      <_C>[
        ('Hareket yönü', '= beklenen yön', _s),
        ('Mesafe', '0,80 – 1,20 m', _s),
        ('Son konumda durma', '≥ 3,0 s', _s),
      ],
      '60 s içinde bitmezse Kaldı'),
  TaskKind.charging: _Expected(
      'Şarj Etme',
      'Modül C · Ö3-3',
      <_C>[
        ('Robot istasyonda', '≤ 0,20 m', _u),
        ('Şarj gecikmesi Δ', '≤ 5,0 s', _s),
        ('Şarj istasyonda başladı', '≤ 0,20 m', _u),
      ],
      '60 s içinde şarj başlamazsa Kaldı'),
  TaskKind.integrated: _Expected(
      'Bütünleşik Görev',
      'Modül E · Ö5',
      <_C>[
        ('A4 Hedefte bekleme', '≥ 5,0 s', _s),
        ('A5 Şarj', 'Δ ≤ 5,0 s', _s),
      ],
      '300 s içinde şarj başlamazsa Kaldı'),
};

void main() {
  group('MD-5 K7: SpecConfig holds the task-criteria.md v2.4 values', () {
    test('thresholds', () {
      expect(SpecConfig.staticBalanceDuration, const Duration(seconds: 30));
      expect(SpecConfig.staticBalanceRecordFor, const Duration(seconds: 32));
      expect(SpecConfig.minDistanceM, 0.80);
      expect(SpecConfig.maxDistanceM, 1.20);
      expect(SpecConfig.guidanceStopHold, const Duration(seconds: 3));
      expect(SpecConfig.guidanceTimeout, const Duration(seconds: 60));
      expect(SpecConfig.chargingTimeout, const Duration(seconds: 60));
      expect(SpecConfig.integratedTimeout, const Duration(seconds: 300));
      expect(SpecConfig.chargeStartWithin, const Duration(seconds: 5));
      expect(SpecConfig.targetWaitDuration, const Duration(seconds: 5));
      expect(SpecConfig.stationRadiusM, 0.20);
      expect(SpecConfig.arrivalRadiusM, 0.01);
      expect(SpecConfig.stillWindow, const Duration(seconds: 1));
      expect(SpecConfig.stillRangeM, 0.03);
      expect(SpecConfig.moveStartM, 0.10);
      expect(SpecConfig.boxSeparationM, 0.20);
      expect(SpecConfig.fallTiltDeg, 45.0);
      expect(SpecConfig.markerLostAfter, const Duration(seconds: 1));
      expect(SpecConfig.linkLostAfter, const Duration(seconds: 2));
    });
  });

  group('MD-5 K7: catalog matches the criteria document', () {
    for (final TaskKind kind in TaskKind.values) {
      test(kind.name, () {
        final TaskInfo info = taskInfo(kind);
        final _Expected e = _doc[kind]!;
        expect(info.title, e.title);
        expect(info.specRef, e.specRef);
        expect(
            info.criteria
                .map((TaskCriterion c) => (c.name, c.threshold, c.tag.label))
                .toList(),
            e.criteria,
            reason: 'names, thresholds, tags and order');
        for (final TaskCriterion c in info.criteria) {
          expect(c.source, isNotEmpty, reason: c.name);
        }
        expect(info.timeout, contains(e.timeout));
        expect(info.info, isNotEmpty);
      });
    }

    test('G4 reminds the 20 cm target distance; others have no notice', () {
      expect(taskInfo(TaskKind.integrated).notice, contains('20 cm'));
      for (final TaskKind k in <TaskKind>[
        TaskKind.staticBalance,
        TaskKind.guidance,
        TaskKind.charging,
      ]) {
        expect(taskInfo(k).notice, isNull, reason: k.name);
      }
    });

    test('common rules carry the T9, T10, T11, T12 thresholds', () {
      final String all = commonRules().join('\n');
      expect(all, contains('45°'));
      expect(all, contains('20 cm'));
      expect(all, contains('2 s'));
      expect(all, contains('1 s'));
      expect(all, contains('SHA-256'));
    });
  });

  group('MD-5 K7: S2b screen', () {
    Future<void> scrollIn(WidgetTester tester, TaskKind kind, Finder f) =>
        tester.scrollUntilVisible(f, 150,
            scrollable: find.descendant(
                of: find.byKey(Key('criteriaList-${kind.name}')),
                matching: find.byType(Scrollable)));

    for (final TaskKind kind in TaskKind.values) {
      testWidgets('opens on the selected task and shows everything: '
          '${kind.name}', (WidgetTester tester) async {
        final Md5Harness h = Md5Harness(tester);
        await h.start(calibration: md5Full);
        await h.tapCard(kind);
        await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('criteriaLink')));
        await h.settle();
        expect(find.byType(TaskCriteriaScreen), findsOneWidget);
        final _Expected e = _doc[kind]!;
        final Finder page = find.byKey(Key('criteriaList-${kind.name}'));
        expect(page, findsOneWidget);
        Finder inPage(Finder f) => find.descendant(of: page, matching: f);
        expect(inPage(find.text(e.title)), findsOneWidget);
        expect(inPage(find.text(e.specRef)), findsOneWidget);
        expect(inPage(find.byKey(const Key('directionSelector'))),
            kind == TaskKind.guidance ? findsOneWidget : findsNothing);
        await scrollIn(tester, kind, inPage(find.text('Geçmek için hepsi sağlanmalı')));
        for (final _C c in e.criteria) {
          final Finder name = inPage(find.text(c.$1));
          await scrollIn(tester, kind, name);
          expect(name, findsOneWidget);
          final Finder card =
              find.ancestor(of: name, matching: find.byType(Card)).first;
          expect(find.descendant(of: card, matching: find.text(c.$2)),
              findsOneWidget, reason: '${c.$1} threshold');
          expect(find.descendant(of: card, matching: find.text(c.$3)),
              findsOneWidget, reason: '${c.$1} tag');
        }
        // Order on screen = order in the element tree (all cards built).
        final List<String> shown = inPage(find.byType(Text))
            .evaluate()
            .map((Element el) => (el.widget as Text).data ?? '')
            .where((String t) => e.criteria.any((_C c) => c.$1 == t))
            .toList();
        expect(shown, e.criteria.map((_C c) => c.$1).toList(),
            reason: 'criteria order');
        await scrollIn(tester, kind, inPage(find.byKey(const Key('commonRules'))));
        await scrollIn(tester, kind, inPage(find.byKey(const Key('timeoutRow'))));
        expect(inPage(find.textContaining(e.timeout)), findsOneWidget);
        await scrollIn(tester, kind, inPage(find.byKey(const Key('infoOnly'))));
        expect(
            tester
                .widget<Text>(inPage(find.byKey(const Key('infoOnly'))))
                .data,
            startsWith('Bilgi olarak raporlanır, kararı etkilemez'));
        await h.finish();
      });
    }

    testWidgets('tags ŞARTNAME and UYGULAMA are shown on S2b (Şarj)',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      await h.tapCard(TaskKind.charging);
      await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('criteriaLink')));
      await h.settle();
      await scrollIn(tester, TaskKind.charging,
          find.text('Şarj istasyonda başladı'));
      expect(find.text(_s), findsWidgets);
      expect(find.text(_u), findsWidgets);
      await h.finish();
    });

    testWidgets('tab switch, then start: the shown task is the one started',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start(calibration: md5Full);
      await h.tapCard(TaskKind.staticBalance);
      await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('criteriaLink')));
      await h.settle();
      await tester.ensureVisible(find.text('Şarj'));
      await tester.pump();
      await tester.tap(find.text('Şarj'));
      await h.settle();
      final Finder start = find.descendant(
          of: find.ancestor(
              of: find.byKey(const Key('criteriaList-charging')),
              matching: find.byType(Column)).first,
          matching: find.byKey(const Key('criteriaStartButton')));
      await tester.tap(
          find.descendant(of: start, matching: find.byType(FilledButton)));
      await h.settle();
      await h.settle();
      expect(find.byType(LiveTestScreen), findsOneWidget);
      expect(h.recorder.starts.single.$1.task, TaskKind.charging);
      expect(h.setup.task, TaskKind.charging);
      await h.finish();
    });

    testWidgets('S2b start follows the gate of the shown task',
        (WidgetTester tester) async {
      final Md5Harness h = Md5Harness(tester);
      await h.start();
      await tester.ensureVisible(find.byKey(const Key('criteriaLink')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('criteriaLink')));
      await h.settle();
      expect(h.enabled('criteriaStartButton'), isTrue, reason: 'G1');
      await tester.ensureVisible(find.text('Bütünleşik'));
      await tester.pump();
      await tester.tap(find.text('Bütünleşik'));
      await h.settle();
      final Finder page = find.ancestor(
          of: find.byKey(const Key('criteriaList-integrated')),
          matching: find.byType(Column)).first;
      final Finder btn = find.descendant(
          of: page, matching: find.byKey(const Key('criteriaStartButton')));
      expect(
          tester
              .widget<FilledButton>(
                  find.descendant(of: btn, matching: find.byType(FilledButton)))
              .enabled,
          isFalse);
      expect(
          tester
              .widget<Text>(find.descendant(
                  of: btn, matching: find.byKey(const Key('startBlockReason'))))
              .data,
          'Kalibrasyon gerekli');
      await h.finish();
    });
  });
}
