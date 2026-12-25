// MD-19: the robot as a cube with a marker on each side. Any face gives the
// same robot pose (front marker terms); two faces at once are averaged.
import 'dart:math' as math;

import 'package:cdtp_app/domain/vision/frame_analyzer.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:cdtp_app/domain/vision/motion_tracker.dart';
import 'package:cdtp_app/domain/vision/robot_body.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/marker_render.dart';
import '../support/marker_sizes.dart';

const double h = 0.10;
const RobotBody body = RobotBody(halfSide: h);

/// Upright robot turned by [yawDeg] about the camera's vertical axis,
/// front face centre at [front]: body → camera rotation.
Mat3 bodyRotation(double yawDeg) =>
    Mat3.rodrigues(Vec3(0, yawDeg * math.pi / 180, 0))
        .mul(const Mat3(<double>[1, 0, 0, 0, -1, 0, 0, 0, -1]));

/// The marker pose a perfect detector would report for [face].
MarkerPose faceMarker(MarkerFace face, Mat3 rb, Vec3 front) {
  final Vec3 fwd = rb * const Vec3(0, 0, 1);
  final Vec3 left = rb * const Vec3(1, 0, 0);
  final Vec3 centre = front - fwd * h;
  final (Vec3 n, Vec3 x) = switch (face) {
    MarkerFace.front => (fwd, left),
    MarkerFace.right => (-left, fwd),
    MarkerFace.back => (-fwd, -left),
    MarkerFace.left => (left, -fwd),
  };
  final Vec3 up = rb * const Vec3(0, 1, 0);
  return MarkerPose(Mat3.columns(x, up, n), centre + n * h, 0.2);
}

void expectSame(MarkerPose got, Mat3 rb, Vec3 front) {
  expect((got.translation - front).length, lessThan(1e-9));
  for (int i = 0; i < 9; i++) {
    expect(got.rotation.m[i], closeTo(rb.m[i], 1e-9));
  }
}

void main() {
  test('each face alone gives the front marker pose', () {
    for (final double yaw in <double>[0, 37, 90, 180, -120]) {
      final Mat3 rb = bodyRotation(yaw);
      const Vec3 front = Vec3(0.3, 0.05, 2.4);
      for (final MarkerFace f in MarkerFace.values) {
        expectSame(body.fromFace(f, faceMarker(f, rb, front)), rb, front);
      }
    }
  });

  test('fuse: ids 3/4/5 become the robot, other markers stay', () {
    final Mat3 rb = bodyRotation(180);
    const Vec3 front = Vec3(0, 0, 2.6);
    final FrameObservation obs = <int, MarkerPose>{
      MarkerIds.robotBack: faceMarker(MarkerFace.back, rb, front),
      MarkerIds.station: MarkerPose(Mat3.identity, const Vec3(1, 0, 3), 0.1),
    };
    final FrameObservation out = body.fuse(obs);
    expect(out.keys.toSet(), <int>{MarkerIds.robot, MarkerIds.station});
    expectSame(out[MarkerIds.robot]!, rb, front);
  });

  test('fuse: two faces at 45° agree and average to the same pose', () {
    final Mat3 rb = bodyRotation(45);
    const Vec3 front = Vec3(-0.2, 0, 2.2);
    final FrameObservation out = body.fuse(<int, MarkerPose>{
      MarkerIds.robot: faceMarker(MarkerFace.front, rb, front),
      MarkerIds.robotLeft: faceMarker(MarkerFace.left, rb, front),
    });
    final MarkerPose p = out[MarkerIds.robot]!;
    expect((p.translation - front).length, lessThan(1e-9));
    final Vec3 f = p.rotation * const Vec3(0, 0, 1);
    expect((f - rb * const Vec3(0, 0, 1)).length, lessThan(1e-9));
  });

  test('heading goes on smoothly past 90° and 180° (turning on the spot)',
      () {
    final MotionTracker tracker = MotionTracker();
    const Vec3 front0 = Vec3(0, 0, 2.5);
    final Vec3 centre = front0 - const Vec3(0, 0, -1) * h;
    double? last;
    for (int i = 0; i <= 120; i++) {
      final double yaw = -i * 2.0; // turning left by up to 240°
      final Mat3 rb = bodyRotation(yaw);
      final Vec3 front = centre + (rb * const Vec3(0, 0, 1)) * h;
      // The camera sees the faces turned towards it.
      final FrameObservation obs = <int, MarkerPose>{};
      MarkerIds.robotFaces.forEach((int id, MarkerFace f) {
        final MarkerPose m = faceMarker(f, rb, front);
        final Vec3 n = m.rotation * const Vec3(0, 0, 1);
        if (n.dot(-m.translation.normalized()) > 0.3) {
          obs[id] = m;
        }
      });
      tracker.add(Duration(milliseconds: i * 66), body.fuse(obs));
      final List<TrackSample> samples = tracker.samples;
      final double? hd = samples.isEmpty ? null : samples.last.headingDeg;
      if (i > 10 && hd != null && last != null) {
        double d = hd - last;
        d = (d + 540) % 360 - 180;
        expect(d.abs(), lessThan(5), reason: 'jump at step $i');
        expect(d, greaterThan(0), reason: 'left turn is positive');
      }
      if (hd != null) {
        last = hd;
      }
    }
    expect(last, isNotNull);
  });

  test('rendered back marker (id 4): robot found, facing away', () {
    final CameraIntrinsics k = CameraIntrinsics.fromFov(
        width: 1280, height: 720, horizontalFovDeg: 65);
    const Vec3 back = Vec3(0.1, 0, 2.0);
    final FrameAnalyzer analyzer = FrameAnalyzer(intrinsics: k, sizes: tenCmSizes);
    final FrameObservation obs = analyzer.analyze(renderScene(
        1280, 720, k, <SceneMarker>[const SceneMarker(4, 0.10, back)]));
    final MarkerPose? robot = obs[MarkerIds.robot];
    expect(robot, isNotNull);
    expect(obs.containsKey(MarkerIds.robotBack), isFalse);
    final Vec3 f = robot!.rotation * const Vec3(0, 0, 1);
    expect(f.z, greaterThan(0.95)); // forward = away from the camera
    // Front face centre = back marker + cube side, away from the camera.
    expect((robot.translation - (back + const Vec3(0, 0, 2 * h))).length,
        lessThan(0.02));
  });
}
