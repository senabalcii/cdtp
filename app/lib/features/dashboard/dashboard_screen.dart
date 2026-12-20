import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/camera_config.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../data/calibration/calibration_store.dart';
import '../../data/camera/camera_service.dart';
import '../../data/record/record_store.dart';
import '../../data/device/device_services.dart';
import '../../demo/demo_world.dart';
import '../../domain/calibration/calibration.dart';
import '../../domain/evaluation/auto_end.dart';
import '../../domain/evaluation/eval_input.dart';
import '../../domain/evaluation/eval_result.dart';
import '../../domain/evaluation/evaluator.dart';
import '../../domain/link/link_monitor.dart';
import '../../domain/record/record_content.dart';
import '../../domain/task/test_task.dart';
import '../calibration/calibration_controller.dart';
import '../calibration/calibration_screen.dart';
import '../connection/connection_screen.dart';
import '../connection/robot_link_controller.dart';
import '../history/history_screen.dart';
import '../result/payload_screen.dart';
import '../result/result_screen.dart';
import '../tasks/task_catalog.dart';
import '../tasks/task_criteria_screen.dart';
import '../tasks/test_setup_controller.dart';
import '../test_run/camera_test_recorder.dart';
import '../test_run/live_test_screen.dart';
import '../test_run/screen_awake.dart';
import '../test_run/test_data_log.dart';
import '../test_run/test_recorder.dart';
import '../test_run/test_session_controller.dart';
import '../test_run/tracking_controller.dart';
import 'camera_notice.dart';
import 'live_panel_state.dart';
import 'live_status_card.dart';
import 'task_selection.dart';

/// S2 Ana Panel / Görev Seçimi (docs/design/screens/s2-dashboard.md).
/// MD-4: link badge and live battery / tilt card. MD-5: calibration row,
/// task cards, expected direction and "Testi Başlat" → S4. MD-6: camera
/// opened here (permission, storage check), video recorded during S4.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    this.setup,
    this.recorder = const NoTestRecorder(),
    this.screenAwake = const WakelockScreenAwake(),
    this.camera,
    this.device = const ChannelDeviceServices(),
    this.analyzerFactory,
    this.calibrationStore = const SharedPreferencesCalibrationStore(),
    this.recordSink,
    this.demo,
  });

  final RobotLinkController controller;

  /// Task choice and calibration; created here when null.
  final TestSetupController? setup;

  /// Video recorder started with the test (camera: MD-6).
  final TestRecorder recorder;

  /// Keeps the screen on during S4.
  final ScreenAwake screenAwake;

  /// Camera for the test video and the analysis frames. The app always
  /// passes one; when null (flow tests only) no camera is required and
  /// [recorder] is used.
  final CameraService? camera;

  /// Free storage and app settings.
  final DeviceServices device;

  /// Marker analysis for the tracker (MD-8); a background isolate when
  /// null. Tests pass a synchronous one.
  final AnalyzerFactory? analyzerFactory;

  /// Where the last calibration is kept (MD-7).
  final CalibrationStore calibrationStore;

  /// Where finished tests are sealed (MD-11); the app's documents folder
  /// when null.
  final RecordSink? recordSink;

  /// Scripted robot of the demo mode (ADR-015); told when a test starts
  /// and ends.
  final DemoWorld? demo;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  RobotLinkController get controller => widget.controller;
  CameraService? get camera => widget.camera;

  late final TestSetupController _setup =
      widget.setup ?? TestSetupController();
  late final TrackingController? _tracking = camera == null
      ? null
      : TrackingController(analyzerFactory: widget.analyzerFactory);
  late final CameraTestRecorder? _cameraRecorder = camera == null
      ? null
      : (CameraTestRecorder(camera!)..onFrame = _tracking!.onFrame);
  late final TestSessionController _session = TestSessionController(
    recorder: _cameraRecorder ?? widget.recorder,
    now: () => controller.now,
  );

  late final Listenable _linkAndSetup =
      Listenable.merge(<Listenable>[controller, _setup]);

  @override
  void initState() {
    super.initState();
    final CameraService? cam = camera;
    if (cam != null) {
      WidgetsBinding.instance.addObserver(this);
      cam.addListener(_syncCamera);
      _syncCamera();
      unawaited(cam.open());
      unawaited(_checkStorage());
      unawaited(_loadCalibration());
    }
  }

  Calibration? _calibration;

  Future<void> _loadCalibration() async {
    final Calibration? c = await widget.calibrationStore.load();
    if (c != null && mounted && _calibration == null) {
      _applyCalibration(c);
    }
  }

  void _applyCalibration(Calibration c) {
    _calibration = c;
    _setup.setCalibration(c.status);
    _tracking?.configure(
      face: c.face,
      sizes: c.sizes,
      horizontalFovDeg: c.horizontalFovDeg,
      stationMarker: c.stationMarker,
    );
  }

  void _syncCamera() {
    final CameraService? cam = camera;
    if (cam == null) {
      return;
    }
    _setup.setCamera(switch (cam.status) {
      CameraStatus.ready => CameraCheck.ok,
      CameraStatus.denied => CameraCheck.denied,
      _ => CameraCheck.notReady,
    });
  }

  Future<void> _checkStorage() async {
    final int? free = await widget.device.freeBytes();
    if (mounted) {
      // Unknown free space does not block: the recording itself reports
      // a failure (S4 banner).
      _setup.setStorageOk(free == null || free >= CameraConfig.minFreeBytes);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraService? cam = camera;
    if (cam == null) {
      return;
    }
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        // Really in the background (not just a system dialog on top).
        _wasInBackground = true;
        if (!cam.isRecording) {
          // Android requires releasing the camera in the background. A
          // running recording is left alone; if the system stops it, S4
          // reports it.
          unawaited(cam.close());
        }
      case AppLifecycleState.resumed:
        // `inactive` → `resumed` alone also happens when the permission
        // prompt closes; reopening then would show the prompt again
        // (review MD-6 Z2). Reopen only after a real background spell or
        // after the user went to the settings from the camera card.
        if (_wasInBackground || _openedSettings) {
          _wasInBackground = false;
          _openedSettings = false;
          if (!cam.isRecording) {
            unawaited(cam.open());
          }
        }
        // Free space may have changed meanwhile; checking it never shows a
        // system prompt.
        unawaited(_checkStorage());
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  bool _wasInBackground = false;
  bool _openedSettings = false;

  Future<void> _openSettings() {
    _openedSettings = true;
    return widget.device.openAppSettings();
  }

  @override
  void dispose() {
    _log.end();
    final CameraService? cam = camera;
    if (cam != null) {
      WidgetsBinding.instance.removeObserver(this);
      cam.removeListener(_syncCamera);
      unawaited(cam.close());
    }
    _cameraRecorder?.dispose();
    _tracking?.dispose();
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
    widget.demo?.beginTest(task, _setup.direction);
    _tracking?.begin();
    final TestRun started = _session.start(
      task: task,
      direction: _setup.direction,
      calibration: _setup.calibration,
    );
    _log.begin(started.startedAt);
    _setup.onTestStarted();
    setState(() => _videoWarning = null);
    final TestRun? done = await Navigator.of(context).push<TestRun>(
      MaterialPageRoute<TestRun>(
        builder: (BuildContext context) =>
            LiveTestScreen(
          session: _session,
          link: controller,
          screenAwake: widget.screenAwake,
          camera: camera,
          tracking: _tracking,
          autoEnd: _tracking == null ? null : _checkAutoEnd,
        ),
      ),
    );
    _tracking?.end();
    widget.demo?.endTest();
    _log.end();
    if (!mounted || done == null) {
      return;
    }
    if (camera != null) {
      unawaited(_checkStorage());
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      key: const Key('testFinishedSnack'),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      content: Text('Test bitti · ${taskInfo(done.task).title} · '
          '${formatElapsed(done.elapsedAt(controller.now))}'),
    ));
    // The video is saved after S4 closes; a failure must still reach the
    // user (review MD-6 Z1).
    await _session.lastStop;
    if (mounted) {
      setState(() => _videoWarning = _session.recordingError);
    }
    await _showResult(done);
  }

  late final TestDataLog _log = TestDataLog(controller);

  /// MD-14: number of tests in a rehearsal (Ö5, 4 independent runs).
  static const int rehearsalRuns = 4;

  /// Rehearsal session id (start time) while one is running.
  String? _rehearsalId;
  final List<bool> _rehearsalResults = <bool>[];

  void _toggleRehearsal(bool on) {
    setState(() {
      _rehearsalId = on ? controller.now.toIso8601String() : null;
      _rehearsalResults.clear();
    });
  }

  /// MD-13: live end rule on the current data (null while it goes on).
  AutoEndReason? _checkAutoEnd() {
    final TestRun? run = _session.run;
    final TrackingController? tracking = _tracking;
    if (run == null || !run.isRunning || tracking == null) {
      return null;
    }
    // G1 ends at 32 s even without camera frames.
    if (run.task != TaskKind.staticBalance && tracking.framesAnalysed == 0) {
      return null;
    }
    return checkAutoEnd(buildEvalInput(
      run: run,
      tracker: tracking.tracker,
      log: _log,
      stationPoint: _calibration?.stationPoint,
      now: _session.elapsed,
    ));
  }

  late final RecordSink _records = widget.recordSink ??
      RecordStore(getApplicationDocumentsDirectory);

  Map<String, Object?>? _recordingInfo() {
    final RecordingResult? r = _cameraRecorder?.result;
    if (r == null) {
      return null;
    }
    return <String, Object?>{
      'videoOffsetMs': r.videoOffset?.inMilliseconds,
      'frames': r.frameCount,
      'averageFps': r.averageFps,
      'longestGapMs': r.longestGap.inMilliseconds,
      'gaps': r.gapCount,
      'error': _session.recordingError,
    };
  }

  /// MD-10: evaluate the finished test; S5 when the box was uncertain,
  /// then S6. Only when the camera analysed frames: without them there is
  /// nothing to measure (flow without camera, or analysis unavailable).
  Future<void> _showResult(TestRun done) async {
    final TrackingController? tracking = _tracking;
    if (!mounted || tracking == null || tracking.framesAnalysed == 0) {
      return;
    }
    PayloadDeclaration? declaration;
    Evaluation? evaluation;
    while (evaluation == null) {
      try {
        evaluation = evaluateTest(buildEvalInput(
          run: done,
          tracker: tracking.tracker,
          log: _log,
          stationPoint: _calibration?.stationPoint,
          declaration: declaration,
        ));
      } on DeclarationRequired {
        if (!mounted) {
          return;
        }
        declaration = await Navigator.of(context).push<PayloadDeclaration>(
          MaterialPageRoute<PayloadDeclaration>(
            builder: (BuildContext context) => const PayloadScreen(),
          ),
        );
        if (declaration == null) {
          return;
        }
      }
    }
    if (!mounted) {
      return;
    }
    // MD-11: seal the record (O3). Without a seal the test is never Geçti.
    final EvalInput input = buildEvalInput(
      run: done,
      tracker: tracking.tracker,
      log: _log,
      stationPoint: _calibration?.stationPoint,
      declaration: declaration,
    );
    StoredRecord? record;
    try {
      record = await _records.seal(
        recordContent(
          run: done,
          evaluation: evaluation,
          input: input,
          events: tracking.tracker.events,
          recording: _recordingInfo(),
          rehearsal: _rehearsalId == null
              ? null
              : <String, Object?>{
                  'session': _rehearsalId,
                  'n': _rehearsalResults.length + 1,
                },
        ),
        videoPath: _cameraRecorder?.result?.videoPath,
      );
    } catch (_) {
      record = null;
    }
    final Evaluation sealed =
        withSealResult(evaluation, sealed: record != null);
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (BuildContext context) =>
          ResultScreen(run: done, evaluation: sealed, record: record),
    ));
    if (_rehearsalId != null && record != null) {
      _rehearsalResults.add(sealed.passed);
      if (_rehearsalResults.length >= rehearsalRuns && mounted) {
        final int ok = _rehearsalResults.where((bool p) => p).length;
        setState(() {
          _rehearsalId = null;
          _rehearsalResults.clear();
        });
        await showDialog<void>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            key: const Key('rehearsalSummary'),
            title: const Text('Prova bitti'),
            content: Text('$ok/$rehearsalRuns Geçti'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tamam'),
              ),
            ],
          ),
        );
      } else if (mounted) {
        setState(() {});
      }
    }
  }

  /// Video problem of the last test, shown on S2 until dismissed.
  String? _videoWarning;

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

  Future<void> _calibrate() async {
    final CameraService? cam = camera;
    if (cam == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Kalibrasyon için kamera gerekli.'),
      ));
      return;
    }
    final Calibration? saved = await Navigator.of(context).push<Calibration>(
      MaterialPageRoute<Calibration>(
        builder: (BuildContext context) => CalibrationScreen(
          controller: CalibrationController(
            camera: cam,
            device: widget.device,
            store: widget.calibrationStore,
            analyzerFactory: widget.analyzerFactory,
            previous: _calibration,
            now: () => controller.now,
          ),
        ),
      ),
    );
    if (saved != null && mounted) {
      _applyCalibration(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 0 ? 'Ana Panel' : 'Raporlar'),
      ),
      bottomNavigationBar: NavigationBar(
        key: const Key('dashboardTabs'),
        selectedIndex: _tab,
        onDestinationSelected: (int i) => setState(() => _tab = i),
        destinations: const <Widget>[
          NavigationDestination(
            key: Key('testTab'),
            icon: Icon(Icons.play_circle_outline),
            selectedIcon: Icon(Icons.play_circle),
            label: 'Test',
          ),
          NavigationDestination(
            key: Key('reportsTab'),
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'Raporlar',
          ),
        ],
      ),
      // The reports are read again each time the tab opens, so a test
      // that just finished is listed.
      body: _tab == 1
          ? HistoryScreen(
              key: const Key('reportsView'), records: _records, embedded: true)
          : _testTab(colors),
    );
  }

  /// Tab shown on the dashboard: 0 = test, 1 = reports (S7).
  int _tab = 0;

  Widget _testTab(StatusColors colors) {
    return SafeArea(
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
          glove: controller.lastGlove,
          gloveAt: controller.lastGloveAt,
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
                      if (widget.demo != null) ...<Widget>[
                        Card(
                          key: const Key('demoCard'),
                          child: SwitchListTile(
                            key: const Key('demoFailSwitch'),
                            title: const Text('Demo modu'),
                            subtitle: const Text(
                                'Robot ve kamera taklit ediliyor. Açıksa '
                                'sonraki test hatalı senaryoyla çalışır.'),
                            value: widget.demo!.failNext,
                            onChanged: (bool v) =>
                                setState(() => widget.demo!.failNext = v),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      LiveStatusCard(state: live),
                      if (_videoWarning != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Semantics(
                            liveRegion: true,
                            child: Card(
                              key: const Key('videoWarning'),
                              child: ListTile(
                                leading: Icon(Icons.videocam_off,
                                    color: colors.warning),
                                title: Text(
                                    'Son testin videosu yok. $_videoWarning.'),
                                trailing: IconButton(
                                  tooltip: 'Kapat',
                                  icon: const Icon(Icons.close),
                                  onPressed: () =>
                                      setState(() => _videoWarning = null),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (camera != null)
                        CameraNotice(
                          camera: camera!,
                          onOpenSettings: _openSettings,
                        ),
                      const SizedBox(height: 16),
                      CalibrationRow(
                        calibration: _setup.calibration,
                        now: controller.now,
                        onCalibrate: _calibrate,
                      ),
                      const SizedBox(height: 16),
                      TaskList(setup: _setup, onOpenCriteria: _openCriteria),
                      if (camera != null)
                        SwitchListTile(
                          key: const Key('rehearsalSwitch'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(_rehearsalId == null
                              ? 'Final provası ($rehearsalRuns tekrar)'
                              : 'Prova: ${_rehearsalResults.length}/'
                                  '$rehearsalRuns test yapıldı'),
                          value: _rehearsalId != null,
                          onChanged: _toggleRehearsal,
                        ),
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
      );
  }
}
