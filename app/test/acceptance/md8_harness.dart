// Shared set-up for the MD-8 acceptance tests (Tester, independent of the
// developer tests in test/domain/). Criteria: docs/backlog.md MD-8.
// Frames come from test/fixtures/aruco/md8/gen_md8.py (OpenCV renderer,
// 1280×720, 65° horizontal field of view); the ground truth in the JSON
// files is the projection used by that renderer, not the app's code.
// Sensor noise is added here so several frames can share one fixture.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cdtp_app/domain/vision/aruco_detector.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';

import '../support/marker_render.dart';

const String md8FixtureDir = 'test/fixtures/aruco/md8';

/// One expected marker of a fixture.
class Md8Truth {
  Md8Truth(this.id, this.size, this.corners, this.translation, this.rotation);

  final int id;
  final double size;
  final List<Point2> corners;
  final Vec3 translation;
  final Mat3 rotation;
}

/// A fixture frame with its ground truth.
class Md8Fixture {
  Md8Fixture._(this.name, this.image, this.intrinsics, this.truth, this.json);

  factory Md8Fixture.load(String name) {
    final GrayImage img = readPgm(gzip.decode(
        File('$md8FixtureDir/$name.pgm.gz').readAsBytesSync()));
    final Map<String, dynamic> js =
        jsonDecode(File('$md8FixtureDir/$name.json').readAsStringSync())
            as Map<String, dynamic>;
    final CameraIntrinsics k = CameraIntrinsics(
      fx: _d(js['fx']),
      fy: _d(js['fy']),
      cx: _d(js['cx']),
      cy: _d(js['cy']),
    );
    final List<Md8Truth> truth = <Md8Truth>[
      for (final dynamic raw in js['markers'] as List<dynamic>)
        _truth(raw as Map<String, dynamic>),
    ];
    return Md8Fixture._(name, img, k, truth, js);
  }

  final String name;
  final GrayImage image;
  final CameraIntrinsics intrinsics;
  final List<Md8Truth> truth;
  final Map<String, dynamic> json;

  Md8Truth truthOf(int id) => truth.firstWhere((Md8Truth t) => t.id == id);

  /// Ids OpenCV's own detector found in the same frame with σ = 3 noise.
  Set<int> get openCvIds => <int>{
        for (final dynamic d in json['opencv_sigma3'] as List<dynamic>)
          ((d as Map<String, dynamic>)['id'] as num).toInt(),
      };

  /// Expected robot floor position (x forward, y left) at the end frame of
  /// an accuracy case, in the robot's start frame.
  Point2 get floorEnd {
    final List<dynamic> p = json['floor_end'] as List<dynamic>;
    return Point2(_d(p[0]), _d(p[1]));
  }

  String get face => json['face'] as String;

  /// The frame with deterministic sensor noise (sum of three uniforms,
  /// standard deviation ≈ [sigma] grey levels).
  GrayImage noisy(int seed, {double sigma = 3}) {
    final Uint8List src = image.data;
    final Uint8List out = Uint8List(src.length);
    int s = 0x9E3779B9 ^ (seed * 7919 + 17);
    double uniform() {
      s = (s * 1103515245 + 12345) & 0x7fffffff;
      return s / 0x7fffffff - 0.5;
    }

    // Var of a sum of three U(-0.5, 0.5) is 0.25 → scale by 2σ.
    final double k = 2 * sigma;
    for (int i = 0; i < src.length; i++) {
      final double v = src[i] + (uniform() + uniform() + uniform()) * k;
      out[i] = v < 0 ? 0 : (v > 255 ? 255 : v.round());
    }
    return GrayImage(image.width, image.height, out);
  }
}

double _d(dynamic v) => (v as num).toDouble();

Md8Truth _truth(Map<String, dynamic> m) {
  final List<dynamic> t = m['translation'] as List<dynamic>;
  final List<dynamic> r = m['rotation'] as List<dynamic>;
  return Md8Truth(
    (m['id'] as num).toInt(),
    _d(m['size']),
    <Point2>[
      for (final dynamic c in m['corners'] as List<dynamic>)
        Point2(_d((c as List<dynamic>)[0]), _d(c[1])),
    ],
    Vec3(_d(t[0]), _d(t[1]), _d(t[2])),
    Mat3(<double>[
      for (final dynamic row in r)
        for (final dynamic v in row as List<dynamic>) _d(v),
    ]),
  );
}

/// Largest distance between corresponding corners, pixels.
double md8CornerError(List<Point2> a, List<Point2> b) {
  double m = 0;
  for (int i = 0; i < 4; i++) {
    final double d = a[i].distanceTo(b[i]);
    if (d > m) {
      m = d;
    }
  }
  return m;
}

/// Angle between two vectors, degrees.
double md8AngleDeg(Vec3 a, Vec3 b) {
  final double c = a.normalized().dot(b.normalized()).clamp(-1.0, 1.0);
  return math.acos(c) * 180 / math.pi;
}

/// Detected markers by id (first of each id).
Map<int, DetectedMarker> md8DetectById(GrayImage img,
    [MarkerDetector detector = const ArucoDetector()]) {
  final Map<int, DetectedMarker> out = <int, DetectedMarker>{};
  for (final DetectedMarker m in detector.detect(img)) {
    out.putIfAbsent(m.id, () => m);
  }
  return out;
}
