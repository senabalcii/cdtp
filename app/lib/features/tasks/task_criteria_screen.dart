import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/task/test_task.dart';
import '../connection/robot_link_controller.dart';
import 'task_catalog.dart';
import 'test_setup_controller.dart';

/// S2b Görev Kriterleri (docs/design/screens/s2b-task-criteria.md).
/// Opens on [initial]; "Bu görevle testi başlat" selects the shown task and
/// pops with `true`, so S2 starts the test.
class TaskCriteriaScreen extends StatelessWidget {
  const TaskCriteriaScreen({
    super.key,
    required this.setup,
    required this.link,
    this.initial = TaskKind.staticBalance,
  });

  final TestSetupController setup;
  final RobotLinkController link;
  final TaskKind initial;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: TaskKind.values.length,
      initialIndex: initial.index,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Görev kriterleri'),
          bottom: TabBar(
            key: const Key('taskTabs'),
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: <Widget>[
              for (final TaskKind kind in TaskKind.values)
                Tab(text: taskInfo(kind).tabLabel),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: <Widget>[
              for (final TaskKind kind in TaskKind.values)
                _TaskCriteriaPage(kind: kind, setup: setup, link: link),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskCriteriaPage extends StatelessWidget {
  const _TaskCriteriaPage({
    required this.kind,
    required this.setup,
    required this.link,
  });

  final TaskKind kind;
  final TestSetupController setup;
  final RobotLinkController link;

  @override
  Widget build(BuildContext context) {
    final TaskInfo info = taskInfo(kind);
    final TextTheme text = Theme.of(context).textTheme;
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: ListView(
            key: Key('criteriaList-${kind.name}'),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            children: <Widget>[
              Text(info.title, style: text.titleLarge),
              const SizedBox(height: 4),
              Text(info.specRef, style: TextStyle(color: colors.muted)),
              if (kind.needsDirection) ...<Widget>[
                const SizedBox(height: 12),
                Text('Beklenen yön', style: text.labelLarge),
                const SizedBox(height: 6),
                DirectionSelector(setup: setup),
              ],
              const SizedBox(height: 16),
              Text(info.goal, style: text.bodyLarge),
              const SizedBox(height: 6),
              Text(info.ending, style: text.bodyLarge),
              if (info.notice != null) ...<Widget>[
                const SizedBox(height: 12),
                _Note(
                  key: const Key('taskNotice'),
                  icon: Icons.info_outline,
                  color: colors.warning,
                  text: info.notice!,
                ),
              ],
              const SizedBox(height: 20),
              Text('Geçmek için hepsi sağlanmalı', style: text.titleLarge),
              const SizedBox(height: 8),
              for (final TaskCriterion c in info.criteria) _CriterionTile(c),
              const SizedBox(height: 12),
              Card(
                key: const Key('commonRules'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Ortak şartlar', style: text.labelLarge),
                      const SizedBox(height: 6),
                      for (final String rule in commonRules())
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('• $rule'),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _Note(
                key: const Key('timeoutRow'),
                icon: Icons.timer_outlined,
                color: colors.muted,
                text: 'Zaman aşımı: ${info.timeout}',
              ),
              const SizedBox(height: 12),
              Text('$infoOnlyNote: ${info.info} Bağlantı kopmaları.',
                  key: const Key('infoOnly'),
                  style: TextStyle(color: colors.muted)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[setup, link]),
            builder: (BuildContext context, Widget? _) {
              final StartBlock? block =
                  setup.blockFor(link.status, task: kind);
              return StartButton(
                key: const Key('criteriaStartButton'),
                label: 'Bu görevle testi başlat',
                block: block,
                onPressed: () {
                  setup.select(kind);
                  Navigator.of(context).pop(true);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CriterionTile extends StatelessWidget {
  const _CriterionTile(this.c);

  final TaskCriterion c;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final Color tagColor = Theme.of(context).colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(c.name, style: text.labelLarge),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    border: Border.all(color: tagColor),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    c.tag.label,
                    style: TextStyle(
                        color: tagColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(c.threshold,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(c.source, style: TextStyle(color: colors.muted)),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}

/// İleri / Geri choice for G2 (S2 and S2b share it through [setup]).
class DirectionSelector extends StatelessWidget {
  const DirectionSelector({super.key, required this.setup});

  final TestSetupController setup;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: setup,
      builder: (BuildContext context, Widget? _) =>
          SegmentedButton<ExpectedDirection>(
        key: const Key('directionSelector'),
        emptySelectionAllowed: true,
        showSelectedIcon: false,
        segments: <ButtonSegment<ExpectedDirection>>[
          for (final ExpectedDirection d in ExpectedDirection.values)
            ButtonSegment<ExpectedDirection>(
              value: d,
              label: Text(directionLabel(d)),
            ),
        ],
        selected: <ExpectedDirection>{
          if (setup.direction != null) setup.direction!,
        },
        onSelectionChanged: (Set<ExpectedDirection> s) =>
            setup.setDirection(s.isEmpty ? null : s.first),
      ),
    );
  }
}

/// Primary 64 dp start button with the reason it is disabled below it
/// (s2-dashboard.md item 5).
class StartButton extends StatelessWidget {
  const StartButton({
    super.key,
    required this.label,
    required this.block,
    required this.onPressed,
  });

  final String label;
  final StartBlock? block;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton(
          onPressed: block == null ? onPressed : null,
          child: Text(label, textAlign: TextAlign.center),
        ),
        if (block != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              startBlockText(block!),
              key: const Key('startBlockReason'),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.warning),
            ),
          ),
      ],
    );
  }
}
