// Synthetic camera frames with ArUco markers at known poses (MD-8 tests).
// Pure Dart projective renderer, supersampled. Cross-checked against
// OpenCV-rendered fixtures in test/fixtures/aruco/.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cdtp_app/domain/vision/aruco_dictionary.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';

/// A marker in the scene: [id] printed with side [sizeM], centre at
/// [position] (camera coordinates, metres), turned by [yawDeg] about the
/// vertical axis and [rollDeg] in its own plane.
class SceneMarker {
  const SceneMarker(
    this.id,
    this.sizeM,
    this.position, {
    this.yawDeg = 0,
    this.rollDeg = 0,
    this.pitchDeg = 0,
  });

  final int id;
  final double sizeM;
  final Vec3 position;
  final double yawDeg;
  final double rollDeg;
  final double pitchDeg;

  /// Rotation marker → camera. Upright marker facing the camera (marker y
  /// up = camera −y, marker z towards the camera = camera −z), then yaw
  /// about the camera's vertical axis, pitch and roll.
  Mat3 get rotation {
    const Mat3 facing = Mat3(<double>[1, 0, 0, 0, -1, 0, 0, 0, -1]);
    final Mat3 yaw = Mat3.rodrigues(Vec3(0, yawDeg * math.pi / 180, 0));
    final Mat3 pitch = Mat3.rodrigues(Vec3(pitchDeg * math.pi / 180, 0, 0));
    final Mat3 roll = Mat3.rodrigues(Vec3(0, 0, rollDeg * math.pi / 180));
    return yaw.mul(pitch).mul(facing).mul(roll);
  }

  /// Image positions of the printed corners TL, TR, BR, BL.
  List<Point2> corners(CameraIntrinsics k) {
    final double h = sizeM / 2;
    final Mat3 r = rotation;
    return <Point2>[
      for (final Point2 p in <Point2>[
        Point2(-h, h),
        Point2(h, h),
        Point2(h, -h),
        Point2(-h, -h),
      ])
        k.project(r * Vec3(p.x, p.y, 0) + position),
    ];
  }
}

/// Renders [markers] (each with a one-cell white quiet zone) on a grey
/// background. [noise] adds deterministic pseudo-random noise.
GrayImage renderScene(
  int width,
  int height,
  CameraIntrinsics k,
  List<SceneMarker> markers, {
  int supersample = 3,
  double noise = 2,
  int seed = 1,
}) {
  final List<(Homography, int)> maps = <(Homography, int)>[];
  for (final SceneMarker m in markers) {
    // Corners of the padded square (8 × 8 cells: 1 quiet + 6 + 1 quiet).
    final double h = m.sizeM / 2 * 8 / 6;
    final Mat3 r = m.rotation;
    final List<Point2> img = <Point2>[
      for (final Point2 p in <Point2>[
        Point2(-h, h),
        Point2(h, h),
        Point2(h, -h),
        Point2(-h, -h),
      ])
        k.project(r * Vec3(p.x, p.y, 0) + m.position),
    ];
    final Homography? inv = Homography.fromPoints(img, const <Point2>[
      Point2(0, 0),
      Point2(8, 0),
      Point2(8, 8),
      Point2(0, 8),
    ]);
    maps.add((inv!, ArucoDict4x4.codes[m.id]));
  }
  final math.Random rnd = math.Random(seed);
  final Uint8List data = Uint8List(width * height);
  final int n = supersample;
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      double acc = 0;
      for (int sy = 0; sy < n; sy++) {
        for (int sx = 0; sx < n; sx++) {
          final double px = x - 0.5 + (sx + 0.5) / n;
          final double py = y - 0.5 + (sy + 0.5) / n;
          double v = 170;
          for (final (Homography inv, int code) in maps) {
            final Point2 c = inv.map(px, py);
            if (c.x < 0 || c.y < 0 || c.x >= 8 || c.y >= 8) {
              continue;
            }
            final int col = c.x.floor();
            final int row = c.y.floor();
            if (col == 0 || row == 0 || col == 7 || row == 7) {
              v = 225; // quiet zone
            } else if (col == 1 || row == 1 || col == 6 || row == 6) {
              v = 30; // border
            } else {
              final int bit = (code >> (15 - ((row - 2) * 4 + (col - 2)))) & 1;
              v = bit == 1 ? 225 : 30;
            }
          }
          acc += v;
        }
      }
      final double noisy = acc / (n * n) + (rnd.nextDouble() * 2 - 1) * noise;
      data[y * width + x] = noisy.round().clamp(0, 255);
    }
  }
  return GrayImage(width, height, data);
}

/// Reads a binary PGM (P5) image.
GrayImage readPgm(List<int> bytes) {
  int pos = 0;
  String token() {
    while (bytes[pos] == 0x20 || bytes[pos] == 0x0a || bytes[pos] == 0x0d || bytes[pos] == 0x09) {
      pos++;
    }
    if (bytes[pos] == 0x23) {
      while (bytes[pos] != 0x0a) {
        pos++;
      }
      return token();
    }
    final int start = pos;
    while (bytes[pos] != 0x20 && bytes[pos] != 0x0a && bytes[pos] != 0x0d && bytes[pos] != 0x09) {
      pos++;
    }
    return String.fromCharCodes(bytes.sublist(start, pos));
  }

  if (token() != 'P5') {
    throw const FormatException('not P5');
  }
  final int w = int.parse(token());
  final int h = int.parse(token());
  token(); // max value
  pos++; // single whitespace
  return GrayImage(w, h, Uint8List.fromList(bytes.sublist(pos, pos + w * h)));
}
