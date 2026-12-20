/// Result of one task evaluation (MD-10, docs/task-criteria.md v2.4).
library;

/// Where a criterion's value comes from.
enum EvalSource {
  camera('kamera'),
  telemetry('telemetri'),
  robotEvent('robot olayı'),
  clock('saat'),
  declaration('kullanıcı beyanı'),
  app('uygulama');

  const EvalSource(this.label);

  final String label;
}

/// [Ş] spec, [U] measurement definition (both decide), [B] information.
enum EvalTag {
  spec('Ş'),
  measurement('U'),
  info('B');

  const EvalTag(this.label);

  final String label;

  bool get decides => this != EvalTag.info;
}

enum EvalStatus {
  /// ✓
  met,

  /// ✕
  failed,

  /// ölçülemedi (decision: Kaldı)
  unmeasurable,

  /// bilgi (no decision)
  info,
}

/// One row of the report (S6).
class CriterionResult {
  const CriterionResult({
    required this.id,
    required this.name,
    required this.tag,
    required this.source,
    required this.status,
    this.measured,
    this.threshold,
    this.note,
  });

  /// Stable id, e.g. "G2.distance", "O1".
  final String id;
  final String name;
  final EvalTag tag;
  final EvalSource source;
  final EvalStatus status;

  /// Measured value as text ("0,98 m"), null when none.
  final String? measured;

  /// Threshold as text ("0,80 – 1,20 m").
  final String? threshold;

  /// Extra explanation ("yaklaşık", "robot durmadı", reason).
  final String? note;

  bool get decides => tag.decides;
}

/// Times of the G4 steps (A4 start/end, A5 arrival / charge).
class StepTimes {
  const StepTimes({
    this.moveStarted,
    this.waitStart,
    this.waitEnd,
    this.arrival,
    this.chargeStart,
  });

  final Duration? moveStarted;
  final Duration? waitStart;
  final Duration? waitEnd;
  final Duration? arrival;
  final Duration? chargeStart;
}

/// Decision with its reasons, criteria rows and (G4) step times.
class Evaluation {
  const Evaluation({
    required this.passed,
    required this.criteria,
    required this.reasons,
    required this.evaluatedUntil,
    this.steps,
    this.timedOut = false,
  });

  final bool passed;

  /// [Ş]/[U] rows first (failed ones on top), then [B] rows.
  final List<CriterionResult> criteria;

  /// Why it failed (Turkish, most important first); empty when passed.
  final List<String> reasons;

  /// Test time the measurement ended (automatic end rule or the end).
  final Duration evaluatedUntil;
  final StepTimes? steps;
  final bool timedOut;
}

/// Thrown when the box was "belirsiz" and no S5 answer was given (O2-6):
/// no report may be produced without it.
class DeclarationRequired implements Exception {
  const DeclarationRequired();

  @override
  String toString() => 'Kutu durumu için kullanıcı beyanı gerekli (S5)';
}
