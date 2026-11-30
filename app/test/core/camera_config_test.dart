import 'package:cdtp_app/core/camera_config.dart';
import 'package:cdtp_app/core/spec_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('longest recording covers G4 timeout + 5 s end rule + margin', () {
    expect(CameraConfig.longestRecording,
        greaterThanOrEqualTo(const Duration(minutes: 6)));
    expect(CameraConfig.recordingMargin > Duration.zero, isTrue);
    expect(
        CameraConfig.longestRecording,
        SpecConfig.integratedTimeout +
            SpecConfig.chargeStartWithin +
            CameraConfig.recordingMargin);
  });

  test('720p and at least 15 analysis fps', () {
    expect(CameraConfig.minVideoHeight, 720);
    expect(CameraConfig.minAnalysisFps, 15);
  });

  test('free storage covers the longest recording', () {
    expect(
        CameraConfig.minFreeBytes,
        greaterThan(CameraConfig.longestRecording.inSeconds *
            CameraConfig.videoBytesPerSecond));
  });
}
