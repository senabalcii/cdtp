import 'package:cdtp_app/domain/vision/frame_analyzer.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/marker_render.dart';
import '../support/marker_sizes.dart';

void main() {
  final CameraIntrinsics k =
      CameraIntrinsics.fromFov(width: 960, height: 540, horizontalFovDeg: 65);

  GrayImage frame(List<SceneMarker> ms) =>
      renderScene(960, 540, k, ms, supersample: 2);

  test('poses for robot, station and box with their own sizes', () {
    final FrameAnalyzer a = FrameAnalyzer(intrinsics: k, sizes: tenCmSizes);
    final FrameObservation obs = a.analyze(frame(const <SceneMarker>[
      SceneMarker(0, 0.10, Vec3(0, 0.1, 2.0)),
      SceneMarker(1, 0.10, Vec3(0.6, 0.15, 2.2)),
      SceneMarker(2, 0.06, Vec3(0, -0.05, 2.0)),
    ]));
    expect(obs.keys.toSet(), <int>{0, 1, 2});
    expect((obs[0]!.translation - const Vec3(0, 0.1, 2.0)).length, lessThan(0.02));
    expect((obs[1]!.translation - const Vec3(0.6, 0.15, 2.2)).length, lessThan(0.02));
    // The 6 cm box marker is only ~22 px wide at 2 m: depth is less exact;
    // T9 only needs changes of 0,10 m.
    expect((obs[2]!.translation - const Vec3(0, -0.05, 2.0)).length, lessThan(0.05));
  });

  test('unknown markers are ignored', () {
    final FrameAnalyzer a = FrameAnalyzer(intrinsics: k, sizes: tenCmSizes);
    final FrameObservation obs = a.analyze(frame(const <SceneMarker>[
      SceneMarker(9, 0.10, Vec3(0, 0, 1.5)),
    ]));
    expect(obs, isEmpty);
    expect(a.window, isNull);
  });

  test('search window follows the robot and gives the same result', () {
    final FrameAnalyzer windowed = FrameAnalyzer(intrinsics: k, sizes: tenCmSizes);
    windowed.analyze(frame(const <SceneMarker>[SceneMarker(0, 0.10, Vec3(0, 0, 1.8))]));
    expect(windowed.window, isNotNull);
    const SceneMarker moved = SceneMarker(0, 0.10, Vec3(0.05, 0, 1.8));
    final GrayImage img = frame(const <SceneMarker>[moved]);
    final MarkerPose a = windowed.analyze(img)[0]!;
    final MarkerPose b = FrameAnalyzer(intrinsics: k, sizes: tenCmSizes).analyze(img)[0]!;
    expect((a.translation - b.translation).length, lessThan(1e-9));
  });

  test('marker jumping outside the window is found in the full frame', () {
    final FrameAnalyzer a = FrameAnalyzer(intrinsics: k, sizes: tenCmSizes);
    a.analyze(frame(const <SceneMarker>[SceneMarker(0, 0.10, Vec3(-0.6, 0, 1.8))]));
    final FrameObservation obs = a.analyze(
        frame(const <SceneMarker>[SceneMarker(0, 0.10, Vec3(0.6, 0, 1.8))]));
    expect(obs[0], isNotNull);
    expect(obs[0]!.translation.x, closeTo(0.6, 0.02));
  });

  test('crop is a view with the right offset', () {
    final GrayImage img = frame(const <SceneMarker>[SceneMarker(0, 0.10, Vec3(0, 0, 1.8))]);
    final GrayImage part = img.crop(100, 50, 200, 100);
    expect(part.width, 200);
    expect(part.at(0, 0), img.at(100, 50));
    expect(part.at(199, 99), img.at(299, 149));
    final GrayImage clipped = img.crop(-10, -10, 50, 50);
    expect(clipped.width, 40);
    expect(clipped.at(0, 0), img.at(0, 0));
    expect(img.crop(2000, 0, 10, 10).width, 0);
  });
}
