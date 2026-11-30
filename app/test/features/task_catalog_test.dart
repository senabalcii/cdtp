import 'package:cdtp_app/core/format.dart';
import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:cdtp_app/features/tasks/task_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every task has a title, pass summary and at least one criterion', () {
    for (final TaskKind kind in TaskKind.values) {
      final TaskInfo info = taskInfo(kind);
      expect(info.kind, kind);
      expect(info.title, isNotEmpty);
      expect(info.passSummary, isNotEmpty);
      expect(info.criteria, isNotEmpty);
      expect(info.timeout, isNotEmpty);
    }
  });

  test('titles match the specification task names', () {
    expect(TaskKind.values.map((TaskKind k) => taskInfo(k).title), <String>[
      'Statik Denge',
      'Robot Yönlendirmesi',
      'Şarj Etme',
      'Bütünleşik Görev',
    ]);
  });

  test('pass summaries match the S2 design text', () {
    expect(taskInfo(TaskKind.staticBalance).passSummary,
        '≥ 30 s düşmeden dengede');
    expect(taskInfo(TaskKind.guidance).passSummary,
        'Yön doğru · 0,80 – 1,20 m · sonra ≥ 3 s dur');
    expect(taskInfo(TaskKind.charging).passSummary,
        'İstasyona varıştan sonra şarj ≤ 5 s');
    expect(taskInfo(TaskKind.integrated).passSummary,
        'Hedefte 5 s bekle · istasyona yerleş · şarj ≤ 5 s');
  });

  test('thresholds are built from SpecConfig', () {
    final TaskInfo g2 = taskInfo(TaskKind.guidance);
    expect(g2.criteria.map((TaskCriterion c) => c.threshold), <String>[
      '= beklenen yön',
      '${formatDecimal(SpecConfig.minDistanceM, 2)} – '
          '${formatMetres(SpecConfig.maxDistanceM)}',
      '≥ ${formatSeconds(SpecConfig.guidanceStopHold, digits: 1)}',
    ]);
    expect(g2.timeout, contains(formatSeconds(SpecConfig.guidanceTimeout)));
    final TaskInfo g3 = taskInfo(TaskKind.charging);
    expect(g3.criteria[1].threshold,
        '≤ ${formatSeconds(SpecConfig.chargeStartWithin, digits: 1)}');
    expect(g3.criteria[0].threshold,
        '≤ ${formatMetres(SpecConfig.stationRadiusM)}');
    expect(g3.timeout, contains(formatSeconds(SpecConfig.chargingTimeout)));
    final TaskInfo g4 = taskInfo(TaskKind.integrated);
    expect(g4.timeout, contains(formatSeconds(SpecConfig.integratedTimeout)));
    expect(g4.criteria.first.threshold,
        '≥ ${formatSeconds(SpecConfig.targetWaitDuration, digits: 1)}');
    expect(taskInfo(TaskKind.staticBalance).ending,
        contains(formatSeconds(SpecConfig.staticBalanceRecordFor)));
  });

  test('criteria tags follow docs/task-criteria.md', () {
    List<CriterionTag> tags(TaskKind k) =>
        taskInfo(k).criteria.map((TaskCriterion c) => c.tag).toList();
    expect(tags(TaskKind.staticBalance), <CriterionTag>[CriterionTag.spec]);
    expect(tags(TaskKind.guidance),
        List<CriterionTag>.filled(3, CriterionTag.spec));
    expect(tags(TaskKind.charging), <CriterionTag>[
      CriterionTag.measurement,
      CriterionTag.spec,
      CriterionTag.measurement,
    ]);
    expect(tags(TaskKind.integrated),
        <CriterionTag>[CriterionTag.spec, CriterionTag.spec]);
    expect(CriterionTag.spec.label, 'ŞARTNAME');
    expect(CriterionTag.measurement.label, 'UYGULAMA');
  });

  test('G4 lists A4 before A5 and reminds about the target distance', () {
    final TaskInfo g4 = taskInfo(TaskKind.integrated);
    expect(g4.criteria.map((TaskCriterion c) => c.name.substring(0, 2)),
        <String>['A4', 'A5']);
    expect(g4.notice, contains(formatCentimetres(SpecConfig.stationRadiusM)));
    for (final TaskKind k in <TaskKind>[
      TaskKind.staticBalance,
      TaskKind.guidance,
      TaskKind.charging,
    ]) {
      expect(taskInfo(k).notice, isNull, reason: k.name);
    }
  });

  test('common rules carry the fall, box and loss thresholds', () {
    final String all = commonRules().join(' ');
    expect(all, contains(formatDegrees(SpecConfig.fallTiltDeg)));
    expect(all, contains(formatCentimetres(SpecConfig.boxSeparationM)));
    expect(all, contains(formatSeconds(SpecConfig.linkLostAfter)));
    expect(all, contains('SHA-256'));
  });

  test('every start block has a text', () {
    expect(startBlockText(StartBlock.notConnected), 'Robot bağlı değil');
    expect(startBlockText(StartBlock.noTask), 'Görev seçin');
    expect(startBlockText(StartBlock.calibrationRequired), 'Kalibrasyon gerekli');
    for (final StartBlock b in StartBlock.values) {
      expect(startBlockText(b), isNotEmpty);
    }
    expect(directionLabel(ExpectedDirection.forward), 'İleri');
    expect(directionLabel(ExpectedDirection.backward), 'Geri');
  });
}
