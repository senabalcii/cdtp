import 'spec_config.dart';

/// Camera recording and frame stream settings (MD-6). App choices, derived
/// from the task timeouts in [SpecConfig] where they depend on them.
abstract final class CameraConfig {
  /// Longest recording the app must support without a break: the G4
  /// timeout, the at most 5 s end rule after charging and a margin
  /// (docs/task-criteria.md "Zaman aşımları ve kayıt süresi").
  static Duration get longestRecording =>
      SpecConfig.integratedTimeout +
      SpecConfig.chargeStartWithin +
      recordingMargin;

  /// Margin on top of the task rules in [longestRecording].
  static const Duration recordingMargin = Duration(seconds: 55);

  /// Horizontal field of view assumed for the analysis frames until the
  /// camera is calibrated (MD-7), degrees; typical for a phone's main
  /// camera in 16:9 video.
  static const double defaultHorizontalFovDeg = 65.0;

  /// Minimum video height (720p).
  static const int minVideoHeight = 720;

  /// Analysis frames per second the measurement needs (T1: ≥ 15 fps).
  static const double minAnalysisFps = 15.0;

  /// Upper estimate of the 720p video size per second (≈ 12 Mbit/s).
  static const int videoBytesPerSecond = 1500000;

  /// Free storage needed before a test starts: [longestRecording] of video
  /// plus 100 MB for the record files and the system.
  static int get minFreeBytes =>
      longestRecording.inSeconds * videoBytesPerSecond + 100 * 1000 * 1000;

  /// A gap between analysis frames longer than this is reported.
  static const Duration frameGapWarning = Duration(milliseconds: 200);

  /// Window for the measured frame rate.
  static const Duration fpsWindow = Duration(seconds: 2);
}
