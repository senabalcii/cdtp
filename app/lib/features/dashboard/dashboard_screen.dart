import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/link/link_monitor.dart';
import '../../domain/task/test_task.dart';
import '../connection/connection_screen.dart';
import '../connection/robot_link_controller.dart';
import '../tasks/task_catalog.dart';
import '../tasks/task_criteria_screen.dart';
import '../tasks/test_setup_controller.dart';
import '../test_run/live_test_screen.dart';
import '../test_run/screen_awake.dart';
import '../test_run/test_recorder.dart';
import '../test_run/test_session_controller.dart';
import 'live_panel_state.dart';
import 'live_status_card.dart';
import 'task_selection.dart';

/// S2 Ana Panel / Görev Seçimi (docs/design/screens/s2-dashboard.md).
/// MD-4: link badge and live battery / tilt card. MD-5: calibration row,
/// task cards, expected direction and "Testi Başlat" → S4.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    this.setup,
    this.recorder = const NoTestRecorder(),
    this.screenAwake = const WakelockScreenAwake(),
  });

  final RobotLinkController controller;

  /// Task choice and calibration; created here when null.
  final TestSetupController? setup;

  /// Video recorder started with the test (camera: MD-6).
  final TestRecorder recorder;

  /// Keeps the screen on during S4.
  final ScreenAwake screenAwake;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  RobotLinkController get controller => widget.controller;

  late final TestSetupController _setup =
      widget.setup ?? TestSetupController();
  late final TestSessionController _session = TestSessionController(
    recorder: widget.recorder,
    now: () => controller.now,
  );

  late final Listenable _linkAndSetup =
      Listenable.merge(<Listenable>[controller, _setup]);

  @override
  void dispose() {
    _session.dispose();
    if (widget.setup == null) {
      _setup.dispose();
    }
    super.dispose();
  }

  Future<void> _start() async {
    final TaskKind? task = _setup.task;
    if (task == null || _setup.blockFor(controller.status) != null) {
      return;
    }
    _session.start(
      task: task,
      direction: _setup.direction,
      calibration: _setup.calibration,
    );
    _setup.onTestStarted();
    final TestRun? done = await Navigator.of(context).push<TestRun>(
      MaterialPageRoute<TestRun>(
        builder: (BuildContext context) =>
            LiveTestScreen(
          session: _session,
          link: controller,
          screenAwake: widget.screenAwake,
        ),
      ),
    );
    if (!mounted || done == null) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      key: const Key('testFinishedSnack'),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      content: Text('Test bitti · ${taskInfo(done.task).title} · '
          '${formatElapsed(done.elapsedAt(controller.now))}'),
    ));
  }

  Future<void> _openCriteria() async {
    final bool? start = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => TaskCriteriaScreen(
          setup: _setup,
          link: controller,
          initial: _setup.task ?? TaskKind.staticBalance,
        ),
      ),
    );
    if (start == true && mounted) {
      await _start();
    }
  }

  void _calibrate() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Kalibrasyon ekranı bir sonraki adımda (MD-7) gelecek.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    return Scaffold(
      appBar: AppBar(title: const Text('Ana Panel')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ListenableBuilder(
                listenable: _linkAndSetup,
                builder: (BuildContext context, Widget? _) {
                  final LinkStatusView view =
                      LinkStatusView.of(controller.status, colors);
                  final double? hz = controller.rateHz;
                  final LivePanelState live = LivePanelState.from(
                    controller.lastTelemetry,
                    controller.monitor.lastTelemetryAt,
                    controller.now,
                  );
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: <Widget>[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          key: const Key('linkBadge'),
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: view.color),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(view.icon, color: view.color, size: 18),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  (hz == null ||
                                          controller.status != LinkStatus.connected)
                                      ? view.label
                                      : '${view.label} · ${formatDecimal(hz, 1)} Hz',
                                  style: TextStyle(
                                      color: view.color, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      LiveStatusCard(state: live),
                      const SizedBox(height: 16),
                      CalibrationRow(
                        calibration: _setup.calibration,
                        now: controller.now,
                        onCalibrate: _calibrate,
                      ),
                      const SizedBox(height: 16),
                      TaskList(setup: _setup, onOpenCriteria: _openCriteria),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: ListenableBuilder(
                listenable: _linkAndSetup,
                builder: (BuildContext context, Widget? _) => StartButton(
                  key: const Key('startButton'),
                  label: 'Testi Başlat',
                  block: _setup.blockFor(controller.status),
                  onPressed: _start,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
