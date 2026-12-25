import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/spec_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/camera/camera_service.dart';
import '../../domain/evaluation/auto_end.dart';
import '../../domain/link/link_monitor.dart';
import '../../domain/task/test_task.dart';
import '../connection/robot_link_controller.dart';
import '../dashboard/live_panel_state.dart';
import '../tasks/task_catalog.dart';
import '../../domain/vision/geometry.dart';
import '../../domain/vision/motion_state.dart';
import 'hold_to_finish_button.dart';
import 'screen_awake.dart';
import 'test_session_controller.dart';
import 'tracking_controller.dart';

/// S4 Canlı Test (docs/design/screens/s4-live-test.md), MD-5 part:
/// recording row, stopwatch, live battery / tilt / link and the protected
/// "Testi Bitir". The camera preview (MD-6) and live criteria (MD-10) take
/// their place later. Always dark; back is disabled while the test runs.
/// Pops with the finished [TestRun].
class LiveTestScreen extends StatefulWidget {
  const LiveTestScreen({
    super.key,
    required this.session,
    required this.link,
    this.screenAwake = const WakelockScreenAwake(),
    this.camera,
    this.tracking,
    this.autoEnd,
  });

  final TestSessionController session;
  final RobotLinkController link;

  /// Keeps the screen on from opening until closing S4.
  final ScreenAwake screenAwake;

  /// Source of the live preview (MD-6); a placeholder when null.
  final CameraService? camera;

  /// Marker tracking (MD-8): "İşaretçi görünmüyor" over the preview.
  final TrackingController? tracking;

  /// Live end rule (MD-13), checked every [autoEndCheckEvery]; null
  /// while the test goes on.
  final AutoEndReason? Function()? autoEnd;

  static const Duration autoEndCheckEvery = Duration(milliseconds: 500);

  /// How long "Görev tamamlandı" stays before the result (s4 design).
  static const Duration autoEndNotice = Duration(seconds: 3);

  @override
  State<LiveTestScreen> createState() => _LiveTestScreenState();
}

class _LiveTestScreenState extends State<LiveTestScreen> {
  TestSessionController get session => widget.session;
  RobotLinkController get link => widget.link;

  Timer? _autoTimer;
  Timer? _noticeTimer;
  AutoEndReason? _autoEnded;

  @override
  void initState() {
    super.initState();
    widget.screenAwake.enable();
    if (widget.autoEnd != null) {
      _autoTimer = Timer.periodic(LiveTestScreen.autoEndCheckEvery, (_) {
        if (_autoEnded != null || !session.isRunning) {
          return;
        }
        final AutoEndReason? r = widget.autoEnd!();
        if (r != null) {
          _autoTimer?.cancel();
          // The end time is the moment the rule was met.
          final TestRun? done = session.finish();
          setState(() => _autoEnded = r);
          _noticeTimer = Timer(LiveTestScreen.autoEndNotice, () {
            if (mounted) {
              Navigator.of(context).pop(done);
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _noticeTimer?.cancel();
    widget.screenAwake.disable();
    super.dispose();
  }

  Widget _preview(StatusColors colors) {
    final CameraService? cam = widget.camera;
    final Widget placeholder = Text(
      'Kamera önizlemesi yok',
      style: TextStyle(color: colors.muted),
    );
    if (cam == null) {
      return placeholder;
    }
    return ListenableBuilder(
      listenable: cam,
      builder: (BuildContext context, Widget? _) {
        final Widget? preview = cam.buildPreview();
        return preview == null
            ? placeholder
            : FittedBox(
                key: const Key('livePreview'),
                fit: BoxFit.contain,
                child: SizedBox(
                  width: cam.videoSize?.height ?? 720,
                  height: cam.videoSize?.width ?? 1280,
                  child: preview,
                ),
              );
      },
    );
  }

  void _finish(BuildContext context) {
    if (_autoEnded != null) {
      return; // Already ended; the result follows.
    }
    final TestRun? done = session.finish();
    Navigator.of(context).pop(done);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.dark,
      child: PopScope(
        canPop: false,
        child: Builder(builder: _buildScaffold),
      ),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final TextTheme text = Theme.of(context).textTheme;
    final TestRun? run = session.run;
    final TaskInfo? info = run == null ? null : taskInfo(run.task);
    final ExpectedDirection? direction = run?.direction;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: <Widget>[
                  Row(
                    key: const Key('recordRow'),
                    children: <Widget>[
                      _RecordLabel(camera: widget.camera, colors: colors),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          <String>[
                            if (info != null) info.title,
                            if (direction != null) directionLabel(direction),
                          ].join(' · '),
                          key: const Key('testTitle'),
                          style: text.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  ListenableBuilder(
                    listenable: link,
                    builder: (BuildContext context, Widget? _) =>
                        link.status == LinkStatus.lost ||
                                link.status == LinkStatus.disconnected
                            ? Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Container(
                                  key: const Key('linkLostBanner'),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: colors.danger,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Robot bağlantısı koptu – kayıt sürüyor',
                                    style: TextStyle(
                                      color: Color(0xFF14171A),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                ),
                              )
                            : const SizedBox.shrink(),
                  ),
                  if (_autoEnded != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Container(
                          key: const Key('autoEndBanner'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: switch (_autoEnded!) {
                              AutoEndReason.completed => colors.success,
                              AutoEndReason.timeout => colors.warning,
                              AutoEndReason.fallen => colors.danger,
                            },
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            switch (_autoEnded!) {
                              AutoEndReason.completed => 'Görev tamamlandı',
                              AutoEndReason.timeout =>
                                'Zaman aşımı – test bitti',
                              AutoEndReason.fallen =>
                                'Robot düştü – test başarısız',
                            },
                            style: const TextStyle(
                              color: Color(0xFF14171A),
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ListenableBuilder(
                    listenable: session,
                    builder: (BuildContext context, Widget? _) {
                      final String? error = session.recordingError;
                      if (error == null) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Container(
                            key: const Key('recordingErrorBanner'),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.warning,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$error. Test sürüyor; rapor videosuz olacak.',
                              style: const TextStyle(
                                color: Color(0xFF14171A),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      key: const Key('cameraPreview'),
                      height: 236,
                      alignment: Alignment.center,
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          Center(child: _preview(colors)),
                          if (widget.tracking != null)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              child: _MarkerLostStrip(
                                  tracking: widget.tracking!, colors: colors),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListenableBuilder(
                    listenable: session,
                    builder: (BuildContext context, Widget? _) => Semantics(
                      label: 'Geçen süre',
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatElapsed(session.elapsed),
                          key: const Key('elapsed'),
                          style: text.displayLarge,
                        ),
                      ),
                    ),
                  ),
                  if (widget.tracking != null) ...<Widget>[
                    const SizedBox(height: 8),
                    _MotionBadges(
                        tracking: widget.tracking!, link: link, colors: colors),
                    if (session.run?.task == TaskKind.guidance) ...<Widget>[
                      const SizedBox(height: 8),
                      _DistanceLine(tracking: widget.tracking!, colors: colors),
                    ],
                  ],
                  const SizedBox(height: 16),
                  ListenableBuilder(
                    listenable: link,
                    builder: (BuildContext context, Widget? _) =>
                        _StatusLine(link: link),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: HoldToFinishButton(
                key: const Key('finishButton'),
                onFinished: () => _finish(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Pil · Eğim · Bağlantı (Hz)" (s4-live-test.md item 5).
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.link});

  final RobotLinkController link;

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final LivePanelState live = LivePanelState.from(
          link.lastTelemetry,
          link.monitor.lastTelemetryAt,
          link.now,
          glove: link.lastGlove,
          gloveAt: link.lastGloveAt,
        );
    final double? hz = link.rateHz;
    final Color valueColor = live.stale
        ? colors.muted
        : Theme.of(context).colorScheme.onSurface;
    final String linkText = switch (link.status) {
      LinkStatus.connected =>
        hz == null ? 'Bağlı' : '${formatDecimal(hz, 1)} Hz',
      LinkStatus.weak => 'Zayıf',
      LinkStatus.lost => 'Koptu',
      LinkStatus.connecting => 'Bağlanıyor',
      LinkStatus.disconnected => 'Bağlı değil',
    };
    Widget cell(String label, String value, String key, {Color? color}) =>
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: TextStyle(color: colors.muted)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  key: Key(key),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: color ?? valueColor,
                  ),
                ),
              ),
            ],
          ),
        );
    final Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        cell('Pil', live.batteryText, 'liveBattery'),
        cell('Eğim', live.tiltText, 'liveTilt',
            color: live.tiltWarning ? colors.warning : null),
        cell('Bağlantı', linkText, 'liveLink',
            color: link.status == LinkStatus.connected
                ? colors.success
                : link.status == LinkStatus.weak
                    ? colors.warning
                    : colors.danger),
      ],
    );
    final String glove = <String?>[
      live.gloveText,
      if (live.gloveLinkLost) 'Eldiven–robot: ${live.gloveLinkText}',
    ].whereType<String>().join(' · ');
    if (glove.isEmpty) {
      return row;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        row,
        const SizedBox(height: 4),
        Text(glove,
            key: const Key('liveGlove'),
            style: TextStyle(
                color: live.gloveLinkLost ? colors.warning : colors.muted)),
      ],
    );
  }
}

/// "● KAYIT" while the video is recorded; "KAYIT YOK" (grey) when the
/// camera is not recording (review MD-6 Ö5). Without a camera (flow tests)
/// the label is always shown.
class _RecordLabel extends StatelessWidget {
  const _RecordLabel({required this.camera, required this.colors});

  final CameraService? camera;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    final CameraService? cam = camera;
    Widget label(bool on) => Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(on ? Icons.fiber_manual_record : Icons.videocam_off,
                color: on ? colors.danger : colors.muted, size: 20),
            const SizedBox(width: 6),
            Text(on ? 'KAYIT' : 'KAYIT YOK',
                key: const Key('recordLabel'),
                style: TextStyle(
                    color: on ? colors.danger : colors.muted,
                    fontWeight: FontWeight.w700)),
          ],
        );
    if (cam == null) {
      return label(true);
    }
    return ListenableBuilder(
      listenable: cam,
      builder: (BuildContext context, Widget? _) => label(cam.isRecording),
    );
  }
}

/// Orange strips over the preview: robot marker out of view for more than
/// 1 s (s4-live-test.md "İşaretçi kayıp", T12) and station or phone moved
/// since the calibration (MD-7).
class _MarkerLostStrip extends StatelessWidget {
  const _MarkerLostStrip({required this.tracking, required this.colors});

  final TrackingController tracking;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    Widget strip(String text, String key) => Semantics(
          liveRegion: true,
          child: Container(
            key: Key(key),
            width: double.infinity,
            color: colors.warning,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF14171A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
    return ListenableBuilder(
      listenable: tracking,
      builder: (BuildContext context, Widget? _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (tracking.analysisUnavailable)
            strip('Görüntü analizi yapılamıyor', 'analysisUnavailableStrip')
          else if (tracking.markerLost)
            strip('İşaretçi görünmüyor', 'markerLostStrip'),
          if (tracking.stationMoved)
            strip('İstasyon ya da telefon kaydı – kalibrasyonu yenileyin',
                'stationMovedStrip'),
        ],
      ),
    );
  }
}

/// G2: distance from the start position, measured by the camera on the
/// same filtered floor positions the evaluation uses (Sena, 25.12.2026).
class _DistanceLine extends StatelessWidget {
  const _DistanceLine({required this.tracking, required this.colors});

  final TrackingController tracking;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: tracking,
      builder: (BuildContext context, Widget? _) {
        final Point2? p = tracking.lastSample?.position;
        final double? d = p == null ? null : math.sqrt(p.x * p.x + p.y * p.y);
        final bool inRange = d != null && SpecConfig.isDistanceInRange(d);
        final String range = '${formatDecimal(SpecConfig.minDistanceM, 2)}–'
            '${formatMetres(SpecConfig.maxDistanceM)}';
        return Semantics(
          container: true,
          label: 'Gidilen mesafe: ${d == null ? 'ölçülemiyor' : formatMetres(d)}',
          excludeSemantics: true,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: inRange ? colors.success : colors.muted),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: <Widget>[
                Text('Gidilen mesafe', style: TextStyle(color: colors.muted)),
                const SizedBox(width: 12),
                Text(
                  d == null ? '—' : formatMetres(d),
                  key: const Key('distanceValue'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: inRange ? colors.success : null,
                  ),
                ),
                const Spacer(),
                Text('hedef $range', style: TextStyle(color: colors.muted)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "Hareket" and "Yön" badges next to the stopwatch (s4-live-test.md
/// item 3, MD-9).
class _MotionBadges extends StatelessWidget {
  const _MotionBadges({
    required this.tracking,
    required this.link,
    required this.colors,
  });

  final TrackingController tracking;
  final RobotLinkController link;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[tracking, link]),
      builder: (BuildContext context, Widget? _) {
        final LivePanelState live = LivePanelState.from(
          link.lastTelemetry,
          link.monitor.lastTelemetryAt,
          link.now,
          glove: link.lastGlove,
          gloveAt: link.lastGloveAt,
        );
        final MotionState m = classifyMotion(
          tracking.tracker.samples,
          tracking.latest,
          tiltDeg: live.stale ? null : live.tiltDeg,
        );
        Widget badge(String title, String? value, String key) => Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: colors.muted),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: TextStyle(color: colors.muted)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value ?? '—',
                        key: Key(key),
                        maxLines: 1,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            );
        return Semantics(
          container: true,
          label: 'Hareket: ${m.kind?.label ?? 'bilinmiyor'}, '
              'Yön: ${m.direction?.label ?? 'yok'}',
          excludeSemantics: true,
          child: Row(
            children: <Widget>[
              badge('Hareket', m.kind?.label, 'motionBadge'),
              const SizedBox(width: 8),
              badge('Yön', m.direction?.label, 'directionBadge'),
            ],
          ),
        );
      },
    );
  }
}
