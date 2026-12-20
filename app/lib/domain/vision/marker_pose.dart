import 'dart:math' as math;

import 'geometry.dart';

/// Pinhole camera intrinsics in pixels for the analysed frame size.
class CameraIntrinsics {
  const CameraIntrinsics({
    required this.fx,
    required this.fy,
    required this.cx,
    required this.cy,
  });

  /// From the horizontal field of view (degrees) of a [width]×[height]
  /// frame, square pixels, centred principal point.
  factory CameraIntrinsics.fromFov({
    required int width,
    required int height,
    required double horizontalFovDeg,
  }) {
    final double f =
        (width / 2) / math.tan(horizontalFovDeg * math.pi / 360);
    return CameraIntrinsics(
        fx: f, fy: f, cx: (width - 1) / 2, cy: (height - 1) / 2);
  }

  final double fx;
  final double fy;
  final double cx;
  final double cy;

  /// The same camera for a frame scaled by [k] (e.g. 0.5 for half size).
  CameraIntrinsics scaled(double k) => CameraIntrinsics(
        fx: fx * k,
        fy: fy * k,
        cx: (cx + 0.5) * k - 0.5,
        cy: (cy + 0.5) * k - 0.5,
      );

  Point2 project(Vec3 p) => Point2(fx * p.x / p.z + cx, fy * p.y / p.z + cy);
}

/// Marker pose in camera coordinates (x right, y down, z forward): a point
/// P in the marker frame (x right, y up, z out of the marker towards the
/// viewer, origin at its centre) is at `rotation * P + translation`.
class MarkerPose {
  const MarkerPose(this.rotation, this.translation, this.rmsErrorPx);

  final Mat3 rotation;

  /// Marker centre, metres.
  final Vec3 translation;

  /// Root-mean-square reprojection error of the four corners, pixels.
  final double rmsErrorPx;

  /// Marker axes in camera coordinates.
  Vec3 get xAxis => rotation.column(0);
  Vec3 get yAxis => rotation.column(1);
  Vec3 get zAxis => rotation.column(2);
}

/// Pose of a square marker of side [sizeM] from its four corners (order:
/// top-left, top-right, bottom-right, bottom-left as printed). Homography
/// decomposition, then Gauss–Newton on the reprojection error.
MarkerPose? solveMarkerPose(
  List<Point2> corners,
  double sizeM,
  CameraIntrinsics k,
) {
  final double h = sizeM / 2;
  final List<Point2> obj = <Point2>[
    Point2(-h, h),
    Point2(h, h),
    Point2(h, -h),
    Point2(-h, -h),
  ];
  final List<Point2> norm = <Point2>[
    for (final Point2 c in corners)
      Point2((c.x - k.cx) / k.fx, (c.y - k.cy) / k.fy),
  ];
  final Homography? hm = Homography.fromPoints(obj, norm);
  if (hm == null) {
    return null;
  }
  final Vec3 h1 = hm.column(0);
  final Vec3 h2 = hm.column(1);
  final Vec3 h3 = hm.column(2);
  double lambda = 2 / (h1.length + h2.length);
  if (h3.z * lambda < 0) {
    lambda = -lambda;
  }
  // Nearest pair of orthonormal axes to (h1, h2), symmetric in both.
  final Vec3 a = h1.normalized();
  final Vec3 b = h2.normalized();
  final Vec3 c = (a + b).normalized();
  final Vec3 d = (a - b).normalized();
  final Vec3 r1 = (c + d) * (1 / math.sqrt2);
  final Vec3 r2 = (c - d) * (1 / math.sqrt2);
  Mat3 rot = Mat3.columns(r1, r2, r1.cross(r2));
  Vec3 t = h3 * lambda;

  final List<Vec3> pts = <Vec3>[for (final Point2 p in obj) Vec3(p.x, p.y, 0)];
  double rms = 0;
  for (int iter = 0; iter < 12; iter++) {
    final List<List<double>> jtj =
        List<List<double>>.generate(6, (_) => List<double>.filled(6, 0));
    final List<double> jte = List<double>.filled(6, 0);
    double sq = 0;
    for (int i = 0; i < 4; i++) {
      final Vec3 rp = rot * pts[i];
      final Vec3 pc = rp + t;
      final double z = pc.z;
      if (z <= 0) {
        return null;
      }
      final double eu = k.fx * pc.x / z + k.cx - corners[i].x;
      final double ev = k.fy * pc.y / z + k.cy - corners[i].y;
      sq += eu * eu + ev * ev;
      // d(projection)/d(pc)
      final List<double> du = <double>[k.fx / z, 0, -k.fx * pc.x / (z * z)];
      final List<double> dv = <double>[0, k.fy / z, -k.fy * pc.y / (z * z)];
      // d(pc)/d(w) = -[rp]x ; d(pc)/dt = I
      final List<double> skew = <double>[
        0, rp.z, -rp.y, //
        -rp.z, 0, rp.x, //
        rp.y, -rp.x, 0,
      ];
      for (final (List<double> dp, double e) in <(List<double>, double)>[
        (du, eu),
        (dv, ev),
      ]) {
        final List<double> row = List<double>.filled(6, 0);
        for (int j = 0; j < 3; j++) {
          row[j] = dp[0] * skew[j] + dp[1] * skew[3 + j] + dp[2] * skew[6 + j];
          row[3 + j] = dp[j];
        }
        for (int r = 0; r < 6; r++) {
          jte[r] += row[r] * e;
          for (int cc = 0; cc < 6; cc++) {
            jtj[r][cc] += row[r] * row[cc];
          }
        }
      }
    }
    rms = math.sqrt(sq / 8);
    for (int r = 0; r < 6; r++) {
      jtj[r][r] += 1e-9;
      jte[r] = -jte[r];
    }
    final List<double>? dx = solveLinear(jtj, jte);
    if (dx == null) {
      break;
    }
    rot = Mat3.rodrigues(Vec3(dx[0], dx[1], dx[2])).mul(rot);
    t = t + Vec3(dx[3], dx[4], dx[5]);
    double step = 0;
    for (final double v in dx) {
      step += v * v;
    }
    if (step < 1e-20) {
      break;
    }
  }
  return MarkerPose(rot, t, rms);
}
