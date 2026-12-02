import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/record/record_store.dart';
import '../../domain/evaluation/eval_result.dart';
import '../../domain/task/test_task.dart';
import '../tasks/task_catalog.dart';

/// S6 Sonuç Raporu, MD-10 part (docs/design/screens/s6-result.md): decision
/// band, reasons and the criteria table. The seal, the video and sharing
/// come with MD-11. Read-only: no edit button.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.run,
    required this.evaluation,
    this.record,
  });

  final TestRun run;
  final Evaluation evaluation;

  /// The sealed record (MD-11); null when it could not be produced.
  final StoredRecord? record;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final TextTheme text = Theme.of(context).textTheme;
    final bool passed = evaluation.passed;
    final Color band = passed ? colors.success : colors.danger;
    final List<CriterionResult> decide = <CriterionResult>[
      for (final CriterionResult r in evaluation.criteria)
        if (r.decides) r,
    ];
    final List<CriterionResult> info = <CriterionResult>[
      for (final CriterionResult r in evaluation.criteria)
        if (!r.decides) r,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Sonuç raporu')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Semantics(
              liveRegion: true,
              child: Container(
                key: const Key('decisionBand'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: band,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      passed ? '✓ GEÇTİ' : '✕ KALDI',
                      key: const Key('decisionText'),
                      style: const TextStyle(
                        color: Color(0xFFFFFFFF),
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${taskInfo(run.task).title} · '
                      '${_two(run.startedAt.day)}.${_two(run.startedAt.month)}.'
                      '${run.startedAt.year} ${_two(run.startedAt.hour)}:'
                      '${_two(run.startedAt.minute)}',
                      style: const TextStyle(color: Color(0xFFFFFFFF)),
                    ),
                  ],
                ),
              ),
            ),
            if (evaluation.reasons.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              for (final String r in evaluation.reasons)
                Text('• $r',
                    style: TextStyle(color: colors.danger, fontSize: 16)),
            ],
            const SizedBox(height: 12),
            _SealLine(record: record, colors: colors),
            const SizedBox(height: 16),
            Text('Görev kriterleri ve ortak kurallar', style: text.titleLarge),
            for (final CriterionResult r in decide) _Row(r, colors),
            const SizedBox(height: 16),
            Text('Bilgi (kararı etkilemez)', style: text.titleLarge),
            for (final CriterionResult r in info) _Row(r, colors),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('newTestButton'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Yeni test'),
            ),
          ],
        ),
      ),
    );
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
}

class _Row extends StatelessWidget {
  const _Row(this.r, this.colors);

  final CriterionResult r;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    final (String mark, Color c) = switch (r.status) {
      EvalStatus.met => ('✓', colors.success),
      EvalStatus.failed => ('✕', colors.danger),
      EvalStatus.unmeasurable => ('?', colors.warning),
      EvalStatus.info => ('i', colors.muted),
    };
    return Padding(
      key: Key('criterion-${r.id}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 28,
            child: Text(mark,
                style: TextStyle(
                    color: c, fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('${r.name} · ${r.source.label} [${r.tag.label}]',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(<String>[
                  if (r.measured != null) 'Ölçülen: ${r.measured}',
                  if (r.threshold != null) 'Eşik: ${r.threshold}',
                  if (r.status == EvalStatus.unmeasurable) 'ölçülemedi',
                  if (r.note != null) r.note!,
                ].join(' · ')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "🔒 Kayıt mühürlü · SHA-256 3f9a…c21e · Doğrulandı ✓" or the problem
/// (s6-result.md item 5).
class _SealLine extends StatelessWidget {
  const _SealLine({required this.record, required this.colors});

  final StoredRecord? record;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    final StoredRecord? r = record;
    final String text;
    final Color color;
    if (r == null) {
      text = '⚠ Kayıt üretilemedi';
      color = colors.danger;
    } else if (r.integrity == RecordIntegrity.broken) {
      text = '⚠ Bütünlük bozuk (${r.problem ?? '?'})';
      color = colors.danger;
    } else {
      final String h = r.hash;
      text = '🔒 Kayıt #${r.index} mühürlü · SHA-256 '
          '${h.substring(0, 4)}…${h.substring(h.length - 4)} · Doğrulandı ✓';
      color = colors.success;
    }
    return Text(text,
        key: const Key('sealLine'),
        style: TextStyle(color: color, fontWeight: FontWeight.w600));
  }
}
