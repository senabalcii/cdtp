import '../../core/spec_config.dart';
import '../../data/robot/robot_messages.dart';

/// What the live battery / tilt card shows (MD-4, s2-dashboard.md).
/// Pure Dart so the formatting and thresholds can be tested directly.
class LivePanelState {
  const LivePanelState({
    required this.stale,
    required this.batteryText,
    required this.batteryPercent,
    required this.charging,
    required this.tiltText,
    required this.tiltDeg,
    required this.tiltWarning,
  });

  /// Builds the state from the last telemetry received at [receivedAt].
  /// Data older than [SpecConfig.linkLostAfter] (or none) is stale.
  factory LivePanelState.from(
    TelemetryMessage? telemetry,
    DateTime? receivedAt,
    DateTime now,
  ) {
    final bool stale = telemetry == null ||
        receivedAt == null ||
        now.difference(receivedAt) > SpecConfig.linkLostAfter;
    if (telemetry == null) {
      return const LivePanelState(
        stale: true,
        batteryText: '—',
        batteryPercent: null,
        charging: false,
        tiltText: '—',
        tiltDeg: null,
        tiltWarning: false,
      );
    }
    final int percent = telemetry.batteryPercent.clamp(0, 100);
    return LivePanelState(
      stale: stale,
      batteryText: '$percent %',
      batteryPercent: percent,
      // A stale "charging" must not be shown as if it were current.
      charging: telemetry.charging && !stale,
      tiltText: formatTilt(telemetry.tiltDeg),
      tiltDeg: telemetry.tiltDeg,
      tiltWarning: !stale && telemetry.tiltDeg.abs() > SpecConfig.tiltWarningDeg,
    );
  }

  final bool stale;
  final String batteryText;
  final int? batteryPercent;
  final bool charging;
  final String tiltText;
  final double? tiltDeg;
  final bool tiltWarning;
}

/// Turkish format with one decimal: -1.84 → "-1,8°", 0.04 → "0,0°".
String formatTilt(double deg) {
  final String text = deg.toStringAsFixed(1).replaceAll('.', ',');
  return '${text == '-0,0' ? '0,0' : text}°';
}
