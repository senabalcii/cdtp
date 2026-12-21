import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart';
import 'package:opencv_dart/opencv_dart.dart' as cv;

import '../../domain/vision/aruco_detector.dart';
import '../../domain/vision/geometry.dart';
import '../../domain/vision/gray_image.dart';

/// ArUco `DICT_4X4_50` detection with OpenCV (ADR-017, under evaluation
/// next to the pure Dart [ArucoDetector]). Same output: corners in the
/// marker's own order (top-left, top-right, bottom-right, bottom-left as
/// printed), image pixels, pixel centres at integers. Like the Dart
/// detector, no bit errors are corrected (review MD-8 Z6).
class OpenCvMarkerDetector implements MarkerDetector {
  OpenCvMarkerDetector() {
    final cv.ArucoDetectorParameters params = cv.ArucoDetectorParameters.empty()
      ..cornerRefinementMethod = _cornerRefineSubpix
      ..errorCorrectionRate = 0;
    _detector = cv.ArucoDetector.create(
      cv.ArucoDictionary.predefined(cv.PredefinedDictionaryType.DICT_4X4_50),
      params,
    );
  }

  /// `cv::aruco::CORNER_REFINE_SUBPIX`.
  static const int _cornerRefineSubpix = 1;

  late final cv.ArucoDetector _detector;

  @override
  List<DetectedMarker> detect(GrayImage img) {
    final int n = img.width * img.height;
    final ffi.Pointer<ffi.Uint8> buf = malloc<ffi.Uint8>(n);
    try {
      buf.asTypedList(n).setAll(0, img.data);
      final cv.Mat mat =
          cv.Mat.fromBuffer(img.height, img.width, cv.MatType.CV_8UC1, buf.cast());
      try {
        final (cv.VecVecPoint2f corners, cv.VecI32 ids, cv.VecVecPoint2f rejected) =
            _detector.detectMarkers(mat);
        final List<int> idList = ids.toList();
        final List<DetectedMarker> out = <DetectedMarker>[
          for (int i = 0; i < idList.length; i++)
            DetectedMarker(idList[i], <Point2>[
              for (final cv.Point2f p in corners[i]) Point2(p.x, p.y),
            ]),
        ];
        corners.dispose();
        ids.dispose();
        rejected.dispose();
        return out;
      } finally {
        mat.dispose();
      }
    } finally {
      malloc.free(buf);
    }
  }
}
