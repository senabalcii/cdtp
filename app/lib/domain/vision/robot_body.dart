import 'dart:math' as math;

import 'geometry.dart';
import 'marker_pose.dart';
import 'motion_tracker.dart';

/// The robot as a cube with a marker on each side (MD-19, ADR-018): front
/// id 0, right 3, back 4, left 5, all the same size, upright, centred on
/// their face at the same height.
///
/// Whichever faces the camera sees, [fuse] turns them into one pose under
/// [MarkerIds.robot], expressed as the FRONT marker would be: same
/// rotation (x = robot left, y = up, z = forward) and its centre point.
/// So everything after the analyzer (tracker, calibration, evaluation)
/// works as with a single front marker, but keeps seeing the robot when it
/// turns away.
class RobotBody {
  const RobotBody({this.halfSide = defaultHalfSideM});

  /// Half the cube side until the mechanical team reports it (M6), metres.
  static const double defaultHalfSideM = 0.10;

  /// Marker plane to the robot's vertical axis, metres.
  final double halfSide;

  /// Marker axes of each face in body coordinates (x = left, y = up,
  /// z = forward), as columns: marker x, marker y (up), marker z (out of
  /// the face). Marker → camera = body → camera × this.
  static final Map<MarkerFace, Mat3> _faceInBody = <MarkerFace, Mat3>{
    MarkerFace.front: Mat3.identity,
    MarkerFace.right: Mat3.columns(
        const Vec3(0, 0, 1), const Vec3(0, 1, 0), const Vec3(-1, 0, 0)),
    MarkerFace.back: Mat3.columns(
        const Vec3(-1, 0, 0), const Vec3(0, 1, 0), const Vec3(0, 0, -1)),
    MarkerFace.left: Mat3.columns(
        const Vec3(0, 0, -1), const Vec3(0, 1, 0), const Vec3(1, 0, 0)),
  };

  /// The robot pose seen from one face marker.
  MarkerPose fromFace(MarkerFace face, MarkerPose marker) {
    final Mat3 body = marker.rotation.mul(_faceInBody[face]!.transposed());
    final Vec3 outward = marker.rotation * const Vec3(0, 0, 1);
    final Vec3 forward = body * const Vec3(0, 0, 1);
    // Cube centre, then the front face centre.
    final Vec3 centre = marker.translation - outward * halfSide;
    return MarkerPose(body, centre + forward * halfSide, marker.rmsErrorPx);
  }

  /// Replaces the robot's face markers in [obs] by one robot pose. Two
  /// faces seen at once (robot at about 45°) are averaged, weighted by how
  /// squarely each faces the camera, so the pose does not jump between
  /// faces.
  FrameObservation fuse(FrameObservation obs) {
    final List<(MarkerPose, double)> seen = <(MarkerPose, double)>[];
    for (final MapEntry<int, MarkerFace> f in MarkerIds.robotFaces.entries) {
      final MarkerPose? m = obs[f.key];
      if (m == null) {
        continue;
      }
      final Vec3 outward = m.rotation * const Vec3(0, 0, 1);
      final double facing =
          outward.dot(-m.translation.normalized()).clamp(0.0, 1.0);
      seen.add((fromFace(f.value, m), math.max(facing * facing, 1e-6)));
    }
    final FrameObservation out = <int, MarkerPose>{
      for (final MapEntry<int, MarkerPose> e in obs.entries)
        if (!MarkerIds.isRobot(e.key)) e.key: e.value,
    };
    if (seen.isEmpty) {
      return out;
    }
    if (seen.length == 1) {
      out[MarkerIds.robot] = seen.single.$1;
      return out;
    }
    double wSum = 0;
    Vec3 position = Vec3.zero;
    Vec3 forward = Vec3.zero;
    Vec3 up = Vec3.zero;
    double rms = 0;
    for (final (MarkerPose p, double w) in seen) {
      wSum += w;
      position = position + p.translation * w;
      forward = forward + p.rotation * const Vec3(0, 0, 1) * w;
      up = up + p.rotation * const Vec3(0, 1, 0) * w;
      rms = math.max(rms, p.rmsErrorPx);
    }
    final Vec3 z = forward.normalized();
    final Vec3 x = up.cross(z).normalized();
    final Vec3 y = z.cross(x);
    out[MarkerIds.robot] =
        MarkerPose(Mat3.columns(x, y, z), position * (1 / wSum), rms);
    return out;
  }
}
