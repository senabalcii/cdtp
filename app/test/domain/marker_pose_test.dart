import 'dart:math' as math;

import 'package:cdtp_app/domain/vision/aruco_detector.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/marker_render.dart';

double angleBetween(Mat3 a, Mat3 b) {
  final Mat3 d = a.transposed().mul(b);
  final double tr = d.get(0, 0) + d.get(1, 1) + d.get(2, 2);
  return math.acos(((tr - 1) / 2).clamp(-1.0, 1.0)) * 180 / math.pi;
}

void main() {
  const CameraIntrinsics k =
      CameraIntrinsics(fx: 1000, fy: 1000, cx: 639.5, cy: 359.5);

  test('intrinsics from field of view', () {
    final CameraIntrinsics c =
        CameraIntrinsics.fromFov(width: 1280, height: 720, horizontalFovDeg: 90);
    expect(c.fx, closeTo(640, 1e-9));
    expect(c.cx, 639.5);
    final CameraIntrinsics half = c.scaled(0.5);
    expect(half.fx, closeTo(320, 1e-9));
    expect(half.cx, closeTo(319.5, 1e-9));
  });

  test('exact corners give the exact pose', () {
    for (final SceneMarker m in <SceneMarker>[
      const SceneMarker(0, 0.10, Vec3(0.2, 0.1, 2.5)),
      const SceneMarker(0, 0.10, Vec3(-0.4, 0.2, 1.5), yawDeg: 40),
      const SceneMarker(0, 0.10, Vec3(0.1, -0.1, 3.0), yawDeg: -60, rollDeg: 90),
      const SceneMarker(0, 0.06, Vec3(0, 0, 1.0), pitchDeg: 20, rollDeg: 180),
    ]) {
      final MarkerPose p = solveMarkerPose(m.corners(k), m.sizeM, k)!;
      expect((p.translation - m.position).length, lessThan(1e-6));
      expect(angleBetween(p.rotation, m.rotation), lessThan(1e-3));
      expect(p.rmsErrorPx, lessThan(1e-6));
    }
  });

  test('marker y axis points up (camera -y) for an upright marker', () {
    const SceneMarker m = SceneMarker(0, 0.10, Vec3(0, 0, 2), yawDeg: 25);
    final MarkerPose p = solveMarkerPose(m.corners(k), m.sizeM, k)!;
    expect(p.yAxis.y, closeTo(-1, 1e-6));
    expect(p.zAxis.z, lessThan(0)); // faces the camera
  });

  test('degenerate corners give no pose', () {
    const Point2 p = Point2(10, 10);
    expect(solveMarkerPose(const <Point2>[p, p, p, p], 0.1, k), isNull);
  });

  group('1,0 m movement measured from rendered frames (MD-8: ≤ 5 cm)', () {
    final CameraIntrinsics cam =
        CameraIntrinsics.fromFov(width: 1280, height: 720, horizontalFovDeg: 65);
    const ArucoDetector detector = ArucoDetector();

    Vec3 measure(SceneMarker m) {
      final List<DetectedMarker> d =
          detector.detect(renderScene(1280, 720, cam, <SceneMarker>[m], supersample: 2));
      expect(d, hasLength(1), reason: 'marker at ${m.position}');
      return solveMarkerPose(d.single.corners, m.sizeM, cam)!.translation;
    }

    test('across the image at 2,5 m', () {
      final Vec3 a = measure(const SceneMarker(0, 0.10, Vec3(-0.5, 0.1, 2.5), yawDeg: 5));
      final Vec3 b = measure(const SceneMarker(0, 0.10, Vec3(0.5, 0.1, 2.5), yawDeg: 5));
      expect(((b - a).length - 1.0).abs(), lessThan(0.05));
    });

    test('towards the camera from 2,6 m to 1,6 m', () {
      final Vec3 a = measure(const SceneMarker(0, 0.10, Vec3(0.1, 0.1, 2.6), yawDeg: 10));
      final Vec3 b = measure(const SceneMarker(0, 0.10, Vec3(0.1, 0.1, 1.6), yawDeg: 10));
      expect(((b - a).length - 1.0).abs(), lessThan(0.05));
    });
  });
}
