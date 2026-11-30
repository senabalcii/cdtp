import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/task/test_task.dart';
import '../tasks/task_catalog.dart';
import '../tasks/task_criteria_screen.dart';
import '../tasks/test_setup_controller.dart';

/// "Kalibrasyon: ✓ Hazır (bugün 21:40)" or "⚠ Kalibre edilmedi" with
/// "Kalibre et" (s2-dashboard.md item 3).
class CalibrationRow extends StatelessWidget {
  const CalibrationRow({
    super.key,
    required this.calibration,
    required this.now,
    required this.onCalibrate,
  });

  final CalibrationStatus calibration;
  final DateTime now;
  final VoidCallback onCalibrate;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final DateTime? at = calibration.calibratedAt;
    final bool ready = at != null;
    final String status = !ready
        ? 'Kalibre edilmedi'
        : 'Hazır (${calibrationTimeText(at, now)})'
            '${calibration.hasStation ? '' : ' · istasyon noktası yok'}';
    return Row(
      key: const Key('calibrationRow'),
      children: <Widget>[
        Icon(ready ? Icons.check_circle : Icons.warning_amber,
            color: ready ? colors.success : colors.warning),
        const SizedBox(width: 8),
        Expanded(
          child: Text('Kalibrasyon: $status',
              key: const Key('calibrationStatus')),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          key: const Key('calibrateButton'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: onCalibrate,
          child: const Text('Kalibre et'),
        ),
      ],
    );
  }
}

/// "bugün 21:40" for today, otherwise "28.11 21:40".
String calibrationTimeText(DateTime at, DateTime now) {
  String two(int v) => v.toString().padLeft(2, '0');
  final String time = '${two(at.hour)}:${two(at.minute)}';
  final bool today =
      at.year == now.year && at.month == now.month && at.day == now.day;
  return today ? 'bugün $time' : '${two(at.day)}.${two(at.month)} $time';
}

/// Single-choice task cards with the measurable pass condition, the
/// "Geçme kriterleri ›" link and, for G2, the expected direction.
class TaskList extends StatelessWidget {
  const TaskList({
    super.key,
    required this.setup,
    required this.onOpenCriteria,
  });

  final TestSetupController setup;
  final VoidCallback onOpenCriteria;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final TaskKind? selected = setup.task;
    final bool showBalanceNote = selected == TaskKind.staticBalance &&
        !setup.calibration.isCalibrated;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text('Görev', style: text.titleLarge),
            TextButton(
              key: const Key('criteriaLink'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onOpenCriteria,
              child: const Text('Geçme kriterleri ›'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final TaskKind kind in TaskKind.values) ...<Widget>[
          _TaskCard(
            kind: kind,
            selected: kind == selected,
            onTap: () => setup.select(kind),
          ),
          if (kind == TaskKind.guidance && selected == TaskKind.guidance)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('Beklenen yön', style: text.labelLarge),
                  const SizedBox(height: 6),
                  DirectionSelector(setup: setup),
                ],
              ),
            ),
        ],
        if (showBalanceNote)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Kalibrasyon yok: kamera ölçümleri (uzaklaşma) raporda yer '
              'almayacak.',
              key: const Key('balanceNoCalibrationNote'),
              style: TextStyle(color: colors.warning),
            ),
          ),
      ],
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final TaskKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TaskInfo info = taskInfo(kind);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    return Semantics(
      key: Key('taskCard-${kind.name}'),
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? scheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? scheme.primary : colors.muted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(info.title,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontSize: 18)),
                        const SizedBox(height: 2),
                        Text(info.passSummary,
                            key: Key('passSummary-${kind.name}'),
                            style: TextStyle(color: colors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
