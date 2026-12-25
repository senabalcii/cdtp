import 'dart:math' as math;

import 'aruco_detector.dart';
import 'geometry.dart';
import 'gray_image.dart';
import 'marker_pose.dart';
import 'motion_tracker.dart';
import 'robot_body.dart';

/// Sizes of the printed markers in metres (ekip-talepleri M1, M2, M4;
/// the user can change the robot marker size during calibration, MD-7).
class MarkerSizes {
  const MarkerSizes({
    this.robot = defaultSideM,
    this.station = defaultSideM,
    this.box = defaultSideM,
    this.robotHalfSide = RobotBody.defaultHalfSideM,
  });

  /// Every marker printed with the same [side] (docs/cdtp-isaretciler.pdf).
  const MarkerSizes.uniform(double side,
      {this.robotHalfSide = RobotBody.defaultHalfSideM})
      : robot = side,
        station = side,
        box = side;

  /// Printed side of every marker (Sena, 25.12.2026: all 6 cm), metres.
  static const double defaultSideM = 0.06;

  /// Each of the robot's face markers (ids 0, 3, 4, 5).
  final double robot;
  final double station;
  final double box;

  /// Distance from a face marker to the robot's vertical axis (half the
  /// cube side, ekip-talepleri M6).
  final double robotHalfSide;

  double of(int id) => MarkerIds.isRobot(id)
      ? robot
      : switch (id) {
          MarkerIds.station => station,
          MarkerIds.box => box,
          _ => 0,
        };
}

/// Detects the known markers in one frame and solves their poses. Keeps a
/// search window around the robot marker so later frames only scan that
/// region (full frame again when it is lost). Pure Dart; runs in a
/// background isolate on the phone.
class FrameAnalyzer {
  FrameAnalyzer({
    required this.intrinsics,
    this.sizes = const MarkerSizes(),
    this.detector = const ArucoDetector(),
    this.windowScale = 4.0,
    this.fullScanEvery = 15,
  });

  final CameraIntrinsics intrinsics;
  final MarkerSizes sizes;
  final ArucoDetector detector;

  /// Search window side as a multiple of the marker spread.
  final double windowScale;

  /// Every this many frames the whole frame is scanned even when the
  /// robot is in the window, so the station and the box outside it are
  /// found too (review MD-8 Ö13).
  final int fullScanEvery;
  int _frames = 0;

  (int, int, int, int)? _window;

  /// Last search rectangle (x, y, w, h), or null for the full frame.
  (int, int, int, int)? get window => _window;

  FrameObservation analyze(GrayImage img) {
    _frames++;
    final bool full = fullScanEvery > 0 && _frames % fullScanEvery == 0;
    List<DetectedMarker> found = _detect(img, full ? null : _window);
    if (_window != null &&
        !found.any((DetectedMarker m) => MarkerIds.isRobot(m.id))) {
      found = _detect(img, null);
    }
    final FrameObservation out = <int, MarkerPose>{};
    // The same id twice (a reflection, a second print): keep the largest
    // (review MD-8 Ö7).
    final List<DetectedMarker> ordered = List<DetectedMarker>.of(found)
      ..sort((DetectedMarker a, DetectedMarker b) =>
          b.sidePx.compareTo(a.sidePx));
    for (final DetectedMarker m in ordered) {
      final double size = sizes.of(m.id);
      if (size <= 0 || out.containsKey(m.id)) {
        continue;
      }
      final MarkerPose? pose = solveMarkerPose(m.corners, size, intrinsics);
      if (pose != null) {
        out[m.id] = pose;
      }
    }
    _window = _nextWindow(img, found);
    // The robot's faces (cube, MD-19) become one robot pose.
    return RobotBody(halfSide: sizes.robotHalfSide).fuse(out);
  }

  List<DetectedMarker> _detect(GrayImage img, (int, int, int, int)? win) {
    if (win == null) {
      return detector.detect(img);
    }
    final (int x, int y, int w, int h) = win;
    final GrayImage part = img.crop(x, y, w, h);
    final int ox = x.clamp(0, img.width);
    final int oy = y.clamp(0, img.height);
    return <DetectedMarker>[
      for (final DetectedMarker m in detector.detect(part))
        DetectedMarker(m.id, <Point2>[
          for (final Point2 p in m.corners) Point2(p.x + ox, p.y + oy),
        ]),
    ];
  }

  /// Window around the robot marker and the other known markers, so the
  /// box and the station stay inside it.
  (int, int, int, int)? _nextWindow(
      GrayImage img, List<DetectedMarker> found) {
    final List<DetectedMarker> known = <DetectedMarker>[
      for (final DetectedMarker m in found)
        if (sizes.of(m.id) > 0) m,
    ];
    if (!known.any((DetectedMarker m) => MarkerIds.isRobot(m.id))) {
      return null;
    }
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    double side = 0;
    for (final DetectedMarker m in known) {
      for (final Point2 p in m.corners) {
        minX = math.min(minX, p.x);
        minY = math.min(minY, p.y);
        maxX = math.max(maxX, p.x);
        maxY = math.max(maxY, p.y);
      }
      side = math.max(side, m.sidePx);
    }
    final double margin = side * windowScale;
    final int x = (minX - margin).floor();
    final int y = (minY - margin).floor();
    final int w = (maxX - minX + 2 * margin).ceil();
    final int h = (maxY - minY + 2 * margin).ceil();
    if (w >= img.width * 0.8 && h >= img.height * 0.8) {
      return null; // Not worth cropping.
    }
    return (x, y, w, h);
  }
}
