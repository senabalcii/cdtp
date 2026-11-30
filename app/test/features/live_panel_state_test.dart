import 'package:cdtp_app/core/spec_config.dart';
import 'package:cdtp_app/data/robot/robot_messages.dart';
import 'package:cdtp_app/features/dashboard/live_panel_state.dart';
import 'package:cdtp_app/features/dashboard/tilt_gauge.dart';
import 'package:flutter_test/flutter_test.dart';

TelemetryMessage telemetry({
  int percent = 82,
  bool charging = false,
  double tilt = -1.8,
}) =>
    TelemetryMessage(
      seq: 1,
      robotTimeMs: 0,
      batteryPercent: percent,
      charging: charging,
      tiltDeg: tilt,
    );

void main() {
  final DateTime t0 = DateTime(2026, 11, 30, 18);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  test('no telemetry yet: dashes, stale, no gauge needle', () {
    final LivePanelState s = LivePanelState.from(null, null, t0);
    expect(s.stale, isTrue);
    expect(s.batteryText, '—');
    expect(s.tiltText, '—');
    expect(s.tiltDeg, isNull);
    expect(s.charging, isFalse);
  });

  test('fresh telemetry is formatted in Turkish', () {
    final LivePanelState s = LivePanelState.from(telemetry(), t0, at(500));
    expect(s.stale, isFalse);
    expect(s.batteryText, '82 %');
    expect(s.tiltText, '-1,8°');
    expect(s.tiltWarning, isFalse);
  });

  test('stale strictly after 2 s (same threshold as Koptu)', () {
    expect(SpecConfig.linkLostAfter, const Duration(seconds: 2));
    expect(LivePanelState.from(telemetry(), t0, at(2000)).stale, isFalse);
    expect(LivePanelState.from(telemetry(), t0, at(2001)).stale, isTrue);
  });

  test('stale data keeps the last values but never shows charging', () {
    final LivePanelState s =
        LivePanelState.from(telemetry(charging: true), t0, at(3000));
    expect(s.stale, isTrue);
    expect(s.batteryText, '82 %');
    expect(s.charging, isFalse);
    expect(LivePanelState.from(telemetry(charging: true), t0, at(100)).charging,
        isTrue);
  });

  test('tilt warning strictly above 10° either way, not when stale', () {
    expect(SpecConfig.tiltWarningDeg, 10.0);
    expect(LivePanelState.from(telemetry(tilt: 10.0), t0, t0).tiltWarning, isFalse);
    expect(LivePanelState.from(telemetry(tilt: 10.1), t0, t0).tiltWarning, isTrue);
    expect(LivePanelState.from(telemetry(tilt: -10.1), t0, t0).tiltWarning, isTrue);
    expect(LivePanelState.from(telemetry(tilt: 25), t0, at(2500)).tiltWarning,
        isFalse);
  });

  test('battery is clamped to 0–100', () {
    expect(LivePanelState.from(telemetry(percent: 130), t0, t0).batteryText, '100 %');
    expect(LivePanelState.from(telemetry(percent: -5), t0, t0).batteryText, '0 %');
  });

  test('tilt formatting', () {
    expect(formatTilt(-1.84), '-1,8°');
    expect(formatTilt(0.04), '0,0°');
    expect(formatTilt(-0.04), '0,0°');
    expect(formatTilt(12.26), '12,3°');
    expect(formatTilt(45), '45,0°');
  });

  test('gauge needle angle: 0 upright, ±30° horizontal, clamped beyond', () {
    expect(TiltGauge.needleAngle(0, 30), 0);
    expect(TiltGauge.needleAngle(30, 30), closeTo(1.5708, 1e-4));
    expect(TiltGauge.needleAngle(-30, 30), closeTo(-1.5708, 1e-4));
    expect(TiltGauge.needleAngle(15, 30), closeTo(0.7854, 1e-4));
    expect(TiltGauge.needleAngle(80, 30), TiltGauge.needleAngle(30, 30));
    expect(TiltGauge.needleAngle(-80, 30), TiltGauge.needleAngle(-30, 30));
  });
}
