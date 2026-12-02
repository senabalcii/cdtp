import '../../core/spec_config.dart';
import '../task/test_task.dart';
import 'eval_input.dart';
import 'eval_result.dart';
import 'evaluator.dart';

/// Why a test ended by itself (MD-13).
enum AutoEndReason {
  /// The task's end condition was reached.
  completed,

  /// The task's timeout passed (result Kaldı).
  timeout,
}

/// Checks the end rules of docs/task-criteria.md v2.4 at test time
/// [input.end] (= now), on the same filtered positions the evaluation
/// uses: G1 at 32 s; G2 ≥ 0,80 m and 3 s still, 60 s timeout; G3/G4 the
/// first still moment in the station after charging (at the latest
/// charging + 5 s), timeout 60 s / 300 s for the charging start.
/// Returns null while the test should go on.
AutoEndReason? checkAutoEnd(EvalInput input) {
  final Duration now = input.end;
  if (input.task == TaskKind.staticBalance) {
    return now >= SpecConfig.staticBalanceRecordFor
        ? AutoEndReason.completed
        : null;
  }
  final Evaluation e;
  try {
    // The box state does not change when the test ends.
    e = evaluateTest(EvalInput(
      task: input.task,
      direction: input.direction,
      end: now,
      camera: input.camera,
      telemetry: input.telemetry,
      chargeStarts: input.chargeStarts,
      boxFallenAt: input.boxFallenAt,
      station: input.station,
      calibrated: input.calibrated,
      declaration: PayloadDeclaration.onBoard,
    ));
  } catch (_) {
    return null;
  }
  if (e.timedOut) {
    return AutoEndReason.timeout;
  }
  // The evaluation found its own end before now: the rule is met.
  if (e.evaluatedUntil < now) {
    return AutoEndReason.completed;
  }
  return null;
}
