import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cdtp_app/domain/vision/aruco_detector.dart';
import 'package:cdtp_app/domain/vision/geometry.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:cdtp_app/domain/vision/marker_pose.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/marker_render.dart';

const ArucoDetector detector = ArucoDetector();

double maxCornerError(List<Point2> a, List<Point2> b) {
  double m = 0;
  for (int i = 0; i < 4; i++) {
    final double d = a[i].distanceTo(b[i]);
    if (d > m) {
      m = d;
    }
  }
  return m;
}

void main() {
  group('OpenCV-rendered fixtures', () {
    for (final String name in <String>['scene_a', 'scene_b']) {
      test('$name: ids, corner order and sub-pixel corners', () {
        final GrayImage img = readPgm(gzip.decode(
            File('test/fixtures/aruco/$name.pgm.gz').readAsBytesSync()));
        final Map<String, dynamic> exp = jsonDecode(
                File('test/fixtures/aruco/$name.json').readAsStringSync())
            as Map<String, dynamic>;
        final CameraIntrinsics k = CameraIntrinsics(
          fx: (exp['fx'] as num).toDouble(),
          fy: (exp['fy'] as num).toDouble(),
          cx: (exp['cx'] as num).toDouble(),
          cy: (exp['cy'] as num).toDouble(),
        );
        final List<DetectedMarker> found = detector.detect(img);
        final List<dynamic> markers = exp['markers'] as List<dynamic>;
        expect(found.map((DetectedMarker m) => m.id).toSet(),
            markers.map((dynamic m) => (m as Map<String, dynamic>)['id']).toSet());
        for (final dynamic raw in markers) {
          final Map<String, dynamic> m = raw as Map<String, dynamic>;
          final DetectedMarker d =
              found.firstWhere((DetectedMarker f) => f.id == m['id']);
          final List<Point2> truth = <Point2>[
            for (final dynamic c in m['corners'] as List<dynamic>)
              Point2(((c as List<dynamic>)[0] as num).toDouble(),
                  (c[1] as num).toDouble()),
          ];
          expect(maxCornerError(d.corners, truth), lessThan(0.5),
              reason: 'marker ${m['id']}');
          final MarkerPose pose =
              solveMarkerPose(d.corners, (m['size'] as num).toDouble(), k)!;
          final List<dynamic> t = m['translation'] as List<dynamic>;
          final Vec3 tv = Vec3((t[0] as num).toDouble(),
              (t[1] as num).toDouble(), (t[2] as num).toDouble());
          expect((pose.translation - tv).length, lessThan(0.01),
              reason: 'marker ${m['id']} at $tv, got ${pose.translation}');
        }
      });
    }
  });

  group('rendered scenes', () {
    final CameraIntrinsics k =
        CameraIntrinsics.fromFov(width: 640, height: 360, horizontalFovDeg: 60);

    test('blank image has no markers', () {
      expect(detector.detect(GrayImage.filled(320, 240, 128)), isEmpty);
    });

    for (final (double yaw, double roll) in <(double, double)>[
      (0, 0),
      (35, 0),
      (-50, 0),
      (0, 90),
      (20, 180),
      (-15, -90),
      (0, 33),
    ]) {
      test('yaw $yaw roll $roll: id and corners', () {
        final SceneMarker m =
            SceneMarker(7, 0.10, const Vec3(0.1, 0.05, 1.4), yawDeg: yaw, rollDeg: roll);
        final List<DetectedMarker> found =
            detector.detect(renderScene(640, 360, k, <SceneMarker>[m]));
        expect(found, hasLength(1));
        expect(found.single.id, 7);
        expect(maxCornerError(found.single.corners, m.corners(k)),
            lessThan(0.5));
      });
    }

    test('several markers in one frame', () {
      final List<SceneMarker> ms = <SceneMarker>[
        const SceneMarker(0, 0.10, Vec3(-0.3, 0, 1.5)),
        const SceneMarker(1, 0.10, Vec3(0.3, 0.1, 1.8), yawDeg: 20),
        const SceneMarker(2, 0.06, Vec3(0, -0.1, 1.3), rollDeg: 10),
      ];
      final List<DetectedMarker> found =
          detector.detect(renderScene(640, 360, k, ms));
      expect(found.map((DetectedMarker d) => d.id).toSet(), <int>{0, 1, 2});
    });

    test('a marker cut by the image edge is not reported', () {
      const SceneMarker m = SceneMarker(3, 0.10, Vec3(0.66, 0, 1.2));
      expect(detector.detect(renderScene(640, 360, k, <SceneMarker>[m])),
          isEmpty);
    });

    test('works on a strided buffer (camera Y plane with padding)', () {
      final GrayImage img = renderScene(
          320, 200, CameraIntrinsics.fromFov(width: 320, height: 200, horizontalFovDeg: 60),
          const <SceneMarker>[SceneMarker(4, 0.10, Vec3(0, 0, 1.0))]);
      const int stride = 336;
      final List<int> padded = List<int>.filled(stride * 200, 0);
      for (int y = 0; y < 200; y++) {
        for (int x = 0; x < 320; x++) {
          padded[y * stride + x] = img.at(x, y);
        }
      }
      final GrayImage strided =
          GrayImage(320, 200, Uint8List.fromList(padded), stride: stride);
      expect(detector.detect(strided).map((DetectedMarker d) => d.id), <int>[4]);
    });
  });
}
