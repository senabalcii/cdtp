// ADR-017 evaluation: the OpenCV detector next to the pure Dart one on the
// MD-8 fixtures (ground truth from the generator). Prints a comparison for
// the decision; asserts only that OpenCV works and is not worse at
// finding the markers.
import 'dart:io';

import 'package:cdtp_app/data/vision/opencv_marker_detector.dart';
import 'package:cdtp_app/domain/vision/aruco_detector.dart';
import 'package:cdtp_app/domain/vision/gray_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show debugPrint;

import 'md8_harness.dart';

double _ms(MarkerDetector d, List<GrayImage> frames, {int rounds = 3}) {
  for (final GrayImage g in frames) {
    d.detect(g);
  }
  final Stopwatch sw = Stopwatch()..start();
  int n = 0;
  for (int r = 0; r < rounds; r++) {
    for (final GrayImage g in frames) {
      d.detect(g);
      n++;
    }
  }
  return sw.elapsedMicroseconds / 1000 / n;
}

void main() {
  final List<String> names = <String>[
    for (final FileSystemEntity e in Directory(md8FixtureDir).listSync())
      if (e.path.endsWith('.json'))
        e.uri.pathSegments.last.replaceAll('.json', ''),
  ]..sort();

  test('OpenCV vs Dart: markers found and corner error on the MD-8 fixtures',
      () {
    final OpenCvMarkerDetector cvd = OpenCvMarkerDetector();
    const ArucoDetector dart = ArucoDetector();
    int truthTotal = 0, cvFound = 0, dartFound = 0;
    double cvErr = 0, dartErr = 0;
    int cvErrN = 0, dartErrN = 0;
    for (final String name in names) {
      final Md8Fixture f = Md8Fixture.load(name);
      final GrayImage img = f.noisy(1, sigma: 3);
      final Map<int, DetectedMarker> byCv = md8DetectById(img, cvd);
      final Map<int, DetectedMarker> byDart = md8DetectById(img, dart);
      final List<String> notes = <String>[];
      for (final Md8Truth t in f.truth) {
        if (!f.openCvIds.contains(t.id)) {
          continue; // not findable at all in this frame (tiny / cut off)
        }
        truthTotal++;
        final DetectedMarker? c = byCv[t.id];
        final DetectedMarker? d = byDart[t.id];
        if (c != null) {
          cvFound++;
          cvErr += md8CornerError(c.corners, t.corners);
          cvErrN++;
        } else {
          notes.add('cv missed ${t.id}');
        }
        if (d != null) {
          dartFound++;
          dartErr += md8CornerError(d.corners, t.corners);
          dartErrN++;
        } else {
          notes.add('dart missed ${t.id}');
        }
      }
      final Set<int> truthIds = <int>{for (final Md8Truth t in f.truth) t.id};
      for (final int id in byCv.keys) {
        if (!truthIds.contains(id)) {
          notes.add('cv false id $id');
        }
      }
      for (final int id in byDart.keys) {
        if (!truthIds.contains(id)) {
          notes.add('dart false id $id');
        }
      }
      if (notes.isNotEmpty) {
        debugPrint('CVCMP|$name|${notes.join(', ')}');
      }
    }
    debugPrint('CVCMP|found|OpenCV $cvFound/$truthTotal'
        '|Dart $dartFound/$truthTotal');
    debugPrint('CVCMP|corner error (mean of max, px)'
        '|OpenCV ${(cvErr / cvErrN).toStringAsFixed(2)}'
        '|Dart ${(dartErr / dartErrN).toStringAsFixed(2)}');
    expect(cvFound, greaterThanOrEqualTo(dartFound));
  });

  test('OpenCV vs Dart: time per 1280×720 frame', () {
    final OpenCvMarkerDetector cvd = OpenCvMarkerDetector();
    for (final String name in <String>['clutter', 'rb_multi', 'acc_side_25_0']) {
      final Md8Fixture f = Md8Fixture.load(name);
      final List<GrayImage> frames = <GrayImage>[
        for (int s = 0; s < 3; s++) f.noisy(s, sigma: 3),
      ];
      final double c = _ms(cvd, frames);
      final double d = _ms(const ArucoDetector(), frames);
      debugPrint('CVCMP|time|$name|OpenCV ${c.toStringAsFixed(1)} ms'
          '|Dart ${d.toStringAsFixed(1)} ms');
    }
  });
}
