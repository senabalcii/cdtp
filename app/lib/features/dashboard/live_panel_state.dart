import '../../core/format.dart';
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
    this.hasData = true,
    this.chargingMeasured = true,
    this.gloveText,
    this.gloveLinkText,
    this.gloveLinkLost = false,
  });

  /// Builds the state from the last telemetry received at [receivedAt].
  /// Data older than [SpecConfig.linkLostAfter] (or none) is stale.
  ///
  /// [glove] is the robot's last glove command / glove link, received at
  /// [gloveAt] (MD-18); like the rest, it is not shown as current when
  /// older than the limit.
  factory LivePanelState.from(
    TelemetryMessage? telemetry,
    DateTime? receivedAt,
    DateTime now, {
    GloveMessage? glove,
    DateTime? gloveAt,
  }) {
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
        hasData: false,
      );
    }
    final int? percent = telemetry.batteryPercent?.clamp(0, 100);
    final double? volts = telemetry.batteryVoltage;
    final double? tilt = telemetry.tiltDeg;
    final bool gloveStale = gloveAt == null ||
        now.difference(gloveAt) > SpecConfig.linkLostAfter;
    final GloveCommand? command = gloveStale ? null : glove?.command;
    final GloveLink? link = gloveStale ? null : glove?.link;
    return LivePanelState(
      stale: stale,
      // NA is "not measured", never 0 % (ADR-016).
      batteryText: percent != null
          ? '$percent %'
          : volts != null
              ? '${formatDecimal(volts, 2)} V'
              : notMeasured,
      batteryPercent: percent,
      // A stale "charging" must not be shown as if it were current.
      charging: telemetry.charging == true && !stale,
      chargingMeasured: telemetry.charging != null,
      tiltText: tilt == null ? notMeasured : formatTilt(tilt),
      tiltDeg: tilt,
      tiltWarning:
          !stale && tilt != null && tilt.abs() > SpecConfig.tiltWarningDeg,
      gloveText: command == null ? null : '${command.label} komutu alındı',
      gloveLinkText: link?.label,
      gloveLinkLost: link != null && link != GloveLink.ok,
    );
  }

  /// Shown for a value the robot sends as `NA`.
  static const String notMeasured = 'Ölçülmüyor';

  final bool stale;
  final String batteryText;
  final int? batteryPercent;
  final bool charging;
  final String tiltText;
  final double? tiltDeg;
  final bool tiltWarning;

  /// False before any telemetry arrived.
  final bool hasData;

  /// False when the robot sends the charging state as `NA`.
  final bool chargingMeasured;

  /// "Sağa dön komutu alındı": the command the robot received, not what it
  /// did. Null when none is current.
  final String? gloveText;

  /// Glove–robot link as the robot reports it; independent of the phone's
  /// Bluetooth link.
  final String? gloveLinkText;
  final bool gloveLinkLost;
}

/// Turkish format with one decimal: -1.84 → "-1,8°", 0.04 → "0,0°".
String formatTilt(double deg) {
  final String text = deg.toStringAsFixed(1).replaceAll('.', ',');
  return '${text == '-0,0' ? '0,0' : text}°';
}
