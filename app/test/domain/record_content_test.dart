import 'package:cdtp_app/data/record/record_codec.dart';
import 'package:cdtp_app/domain/evaluation/eval_input.dart';
import 'package:cdtp_app/domain/evaluation/eval_result.dart';
import 'package:cdtp_app/domain/record/record_content.dart';
import 'package:cdtp_app/domain/task/test_task.dart';
import 'package:flutter_test/flutter_test.dart' hide Evaluation;

void main() {
  final TestRun run = TestRun(
    task: TaskKind.guidance,
    direction: ExpectedDirection.backward,
    startedAt: DateTime(2026, 12, 2, 21, 0),
    calibrated: true,
  ).finish(DateTime(2026, 12, 2, 21, 0, 12));
  const Evaluation ev = Evaluation(
    passed: true,
    criteria: <CriterionResult>[
      CriterionResult(
        id: 'G2.distance',
        name: 'Mesafe',
        tag: EvalTag.spec,
        source: EvalSource.camera,
        status: EvalStatus.met,
        measured: '1,00 m',
      ),
    ],
    reasons: <String>[],
    evaluatedUntil: Duration(seconds: 6),
  );
  final EvalInput input = EvalInput(
    task: TaskKind.guidance,
    end: const Duration(seconds: 12),
    telemetry: const <TelemetrySample>[
      TelemetrySample(Duration(milliseconds: 500), tiltDeg: 1),
      TelemetrySample(Duration(milliseconds: 4500), tiltDeg: 1),
    ],
  );

  test('record holds task, time, duration, decision, criteria, drops', () {
    final Map<String, Object?> c =
        recordContent(run: run, evaluation: ev, input: input);
    expect(c['task'], 'guidance');
    expect(c['direction'], 'backward');
    expect(c['startedAt'], '2026-12-02T21:00:00.000');
    expect(c['durationMs'], 12000);
    expect((c['decision']! as Map<String, Object?>)['passed'], isTrue);
    expect((c['criteria']! as List<Object?>), hasLength(1));
    expect(c['linkDrops'], <Object?>[
      <int>[500, 4500],
      <int>[4500, 12000],
    ]);
    // Hashable as canonical JSON.
    expect(recordHash(c), hasLength(64));
  });

  test('without a seal the test is never passed (O3-1)', () {
    final Evaluation e = withSealResult(ev, sealed: false);
    expect(e.passed, isFalse);
    expect(e.criteria.first.id, 'O3');
    expect(e.reasons.first, 'Kayıt üretilemedi');
    final Evaluation ok = withSealResult(ev, sealed: true);
    expect(ok.passed, isTrue);
    expect(ok.criteria.last.status, EvalStatus.met);
  });
}
