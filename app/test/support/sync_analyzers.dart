import 'package:cdtp_app/domain/vision/frame_analyzer.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:cdtp_app/features/test_run/tracking_controller.dart';

/// Synchronous analysis on the test isolate.
class SyncAnalyzers {
  int created = 0;

  /// Set to false to simulate a dead worker.
  bool alive = true;
  int closed = 0;

  /// Field of view of the last analyser created.
  double? lastFov;
  MarkerSizes? lastSizes;

  /// Synthetic test frames are rendered with a 60° camera; [fov] overrides
  /// what the app asks for so poses stay exact.
  double fov = 60;

  Future<AnalyzerHandle> create(
      int w, int h, MarkerSizes sizes, double horizontalFovDeg) async {
    created++;
    lastFov = horizontalFovDeg;
    lastSizes = sizes;
    final FrameAnalyzer a = FrameAnalyzer(
      intrinsics:
          CameraIntrinsics.fromFov(width: w, height: h, horizontalFovDeg: fov),
      sizes: sizes,
    );
    return (
      analyze: (GrayImage img) => Future<FrameObservation?>.value(a.analyze(img)),
      close: () async {
        closed++;
      },
      isAlive: () => alive,
    );
  }
}

