import '../evaluation/eval_input.dart';
import '../evaluation/eval_result.dart';
import '../task/test_task.dart';
import '../vision/motion_tracker.dart';

/// Content of a sealed test record (MD-11 criterion 1): task, date and
/// time, duration, measurements, decision, events, telemetry log and link
/// drops. Plain maps/lists only, so it can be hashed canonically.
Map<String, Object?> recordContent({
  required TestRun run,
  required Evaluation evaluation,
  required EvalInput input,
  List<TrackEvent> events = const <TrackEvent>[],
  Map<String, Object?>? recording,
  Map<String, Object?>? rehearsal,
}) {
  int ms(Duration d) => d.inMilliseconds;
  return <String, Object?>{
    'schema': 1,
    'task': run.task.name,
    'direction': run.direction?.name,
    'startedAt': run.startedAt.toIso8601String(),
    'durationMs': ms(input.end),
    'evaluatedUntilMs': ms(evaluation.evaluatedUntil),
    'calibrated': run.calibrated,
    'decision': <String, Object?>{
      'passed': evaluation.passed,
      'timedOut': evaluation.timedOut,
      'reasons': evaluation.reasons,
    },
    'criteria': <Object?>[
      for (final CriterionResult c in evaluation.criteria)
        <String, Object?>{
          'id': c.id,
          'name': c.name,
          'tag': c.tag.name,
          'source': c.source.name,
          'status': c.status.name,
          'measured': c.measured,
          'threshold': c.threshold,
          'note': c.note,
        },
    ],
    'steps': evaluation.steps == null
        ? null
        : <String, Object?>{
            'moveStartedMs': _opt(evaluation.steps!.moveStarted),
            'waitStartMs': _opt(evaluation.steps!.waitStart),
            'waitEndMs': _opt(evaluation.steps!.waitEnd),
            'arrivalMs': _opt(evaluation.steps!.arrival),
            'chargeStartMs': _opt(evaluation.steps!.chargeStart),
          },
    'declaration': input.declaration?.name,
    'events': <Object?>[
      for (final TrackEvent e in events)
        <String, Object?>{'kind': e.kind.name, 'atMs': ms(e.t), 'value': e.value},
    ],
    'telemetry': <Object?>[
      for (final TelemetrySample s in input.telemetry)
        <String, Object?>{
          'receivedMs': ms(s.receivedAt),
          'tiltDeg': s.tiltDeg,
          'charging': s.charging,
          'fallen': s.fallenState,
        },
    ],
    'chargeStartsMs': <int>[for (final Duration d in input.chargeStarts) ms(d)],
    'linkDrops': _drops(input.telemetry, input.end),
    'recording': recording,
    'rehearsal': rehearsal,
  };
}

int? _opt(Duration? d) => d?.inMilliseconds;

/// T11 gaps (> 2 s between arrivals) as [fromMs, toMs] pairs.
List<Object?> _drops(List<TelemetrySample> t, Duration end) {
  final List<Object?> out = <Object?>[];
  Duration last = Duration.zero;
  for (final TelemetrySample s in t) {
    if (s.receivedAt - last > const Duration(seconds: 2)) {
      out.add(<int>[last.inMilliseconds, s.receivedAt.inMilliseconds]);
    }
    last = s.receivedAt;
  }
  if (end - last > const Duration(seconds: 2)) {
    out.add(<int>[last.inMilliseconds, end.inMilliseconds]);
  }
  return out;
}

/// Adds O3 ("Kayıt üretildi ve mühürlendi" [Ş]) to [e]: without a seal
/// the test can never be "Geçti" (scenario O3-1).
Evaluation withSealResult(Evaluation e, {required bool sealed}) {
  final CriterionResult o3 = CriterionResult(
    id: 'O3',
    name: 'Kayıt üretildi ve mühürlendi',
    tag: EvalTag.spec,
    source: EvalSource.app,
    status: sealed ? EvalStatus.met : EvalStatus.failed,
    measured: sealed ? 'SHA-256' : 'kayıt üretilemedi',
    note: sealed ? null : 'Kayıt üretilemedi',
  );
  return Evaluation(
    passed: e.passed && sealed,
    criteria: sealed
        ? <CriterionResult>[...e.criteria, o3]
        : <CriterionResult>[o3, ...e.criteria],
    reasons: sealed ? e.reasons : <String>['Kayıt üretilemedi', ...e.reasons],
    evaluatedUntil: e.evaluatedUntil,
    steps: e.steps,
    timedOut: e.timedOut,
  );
}
