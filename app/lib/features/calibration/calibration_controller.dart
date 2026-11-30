import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../../core/camera_config.dart';
import '../../data/calibration/calibration_store.dart';
import '../../data/camera/camera_service.dart';
import '../../data/device/device_services.dart';
import '../../domain/calibration/calibration.dart';
import '../../domain/vision/frame_analyzer.dart';
import '../../domain/vision/geometry.dart';
import '../../domain/vision/gray_image.dart';
import '../../domain/vision/marker_pose.dart';
import '../../domain/vision/motion_tracker.dart';
import '../test_run/tracking_controller.dart';

/// S3 steps (docs/design/screens/s3-calibration.md).
enum CalibrationStep { place, size, station, verify }

/// Drives the S3 calibration (MD-7): camera frames without recording →
/// marker poses → place / size / station / 1 m check → [Calibration].
class CalibrationController extends ChangeNotifier {
  CalibrationController({
    required this.camera,
    required this.device,
    required this.store,
    AnalyzerFactory? analyzerFactory,
    Calibration? previous,
    DateTime Function()? now,
  })  : _factory = analyzerFactory ?? TrackingController.isolateAnalyzer,
        _now = now ?? (() => clock.now()),
        _sizeM = previous?.robotMarkerSizeM ??
            CalibrationLimits.defaultMarkerSizeM,
        _face = previous?.face ?? MarkerFace.front;

  final CameraService camera;
  final DeviceServices device;
  final CalibrationStore store;
  final AnalyzerFactory _factory;
  final DateTime Function() _now;

  /// How recent the last sighting must be to count as "seen".
  static const Duration seenWithin = Duration(seconds: 1);

  /// Frames averaged (median) for the station point and the check.
  static const Duration averageOver = Duration(milliseconds: 500);

  CalibrationStep _step = CalibrationStep.place;
  double _sizeM;
  MarkerFace _face;
  double _fov = CameraConfig.defaultHorizontalFovDeg;
  bool _fovFromDevice = false;

  AnalyzerHandle? _handle;
  Future<void>? _starting;
  (int, int)? _frameSize;
  bool _disposed = false;
  int _generation = 0;
  String? _error;

  final List<(DateTime, Map<int, MarkerPose>)> _recent =
      <(DateTime, Map<int, MarkerPose>)>[];
  DateTime? _robotSeenAt;
  DateTime? _stationSeenAt;

  Vec3? _stationPoint;
  Vec3? _stationMarker;
  FloorFrame? _verifyFrame;
  Point2? _verifyStart;
  double? _measuredM;

  CalibrationStep get step => _step;
  double get markerSizeM => _sizeM;
  MarkerFace get face => _face;
  double get horizontalFovDeg => _fov;
  bool get fovFromDevice => _fovFromDevice;
  String? get error => _error;

  bool get robotSeen => _seen(_robotSeenAt);
  bool get stationSeen => _seen(_stationSeenAt);
  bool get hasStationPoint => _stationPoint != null;
  bool get verifyStarted => _verifyStart != null;

  /// Distance from the check start, metres (floor plane).
  double? get measuredM => _measuredM;

  bool _seen(DateTime? at) =>
      at != null && _now().difference(at) <= seenWithin;

  /// Opens the frame stream and reads the lens field of view.
  Future<void> start() async {
    final double? fov = await device.horizontalFovDeg();
    if (fov != null) {
      _fov = fov;
      _fovFromDevice = true;
    }
    try {
      if (camera.status != CameraStatus.ready) {
        await camera.open();
      }
      await camera.startFrameStream(_onFrame);
      _error = null;
    } catch (_) {
      _error = 'Kamera görüntüsü alınamadı.';
    }
    _notify();
  }

  Future<void> stop() async {
    await camera.stopFrameStream();
    _closeAnalyzer();
  }

  // --- frames ----------------------------------------------------------------

  void _onFrame(CameraFrame frame) {
    final GrayImage? img = frame.gray;
    if (img == null || _disposed) {
      return;
    }
    final AnalyzerHandle? h = _handle;
    if (h == null || _frameSize != (img.width, img.height)) {
      _startAnalyzer(img.width, img.height);
      return;
    }
    final Future<FrameObservation?>? result = h.analyze(img);
    if (result == null) {
      return;
    }
    final int generation = _generation;
    final DateTime at = frame.receivedAt;
    unawaited(result.then((FrameObservation? obs) {
      if (obs != null && generation == _generation && !_disposed) {
        _onObservation(at, obs);
      }
    }));
  }

  void _startAnalyzer(int width, int height) {
    if (_starting != null) {
      return;
    }
    _closeAnalyzer();
    _frameSize = (width, height);
    final int generation = _generation;
    _starting = _factory(width, height, MarkerSizes(robot: _sizeM), _fov)
        .then((AnalyzerHandle h) {
      _starting = null;
      if (_disposed || generation != _generation) {
        unawaited(h.close());
      } else {
        _handle = h;
      }
    }, onError: (Object _) {
      _starting = null;
      _frameSize = null;
    });
  }

  void _closeAnalyzer() {
    final AnalyzerHandle? h = _handle;
    _handle = null;
    _frameSize = null;
    if (h != null) {
      unawaited(h.close());
    }
  }

  void _onObservation(DateTime at, Map<int, MarkerPose> obs) {
    if (obs.containsKey(MarkerIds.robot)) {
      _robotSeenAt = at;
    }
    if (obs.containsKey(MarkerIds.station)) {
      _stationSeenAt = at;
    }
    _recent.add((at, obs));
    _recent.removeWhere(((DateTime, Map<int, MarkerPose>) r) =>
        at.difference(r.$1) > averageOver);
    final FloorFrame? frame = _verifyFrame;
    final Point2? start = _verifyStart;
    final Vec3? robot = _median(MarkerIds.robot);
    if (frame != null && start != null && robot != null) {
      final Point2 p = frame.toFloor(robot);
      _measuredM = p.distanceTo(start);
    }
    _notify();
  }

  /// Median position of marker [id] over the last [averageOver].
  Vec3? _median(int id) {
    final List<Vec3> pts = <Vec3>[
      for (final (DateTime, Map<int, MarkerPose>) r in _recent)
        if (r.$2[id] != null) r.$2[id]!.translation,
    ];
    return pts.isEmpty ? null : medianPoint(pts);
  }

  MarkerPose? _latestPose(int id) {
    for (int i = _recent.length - 1; i >= 0; i--) {
      final MarkerPose? p = _recent[i].$2[id];
      if (p != null) {
        return p;
      }
    }
    return null;
  }

  // --- steps -----------------------------------------------------------------

  bool get canGoNext => switch (_step) {
        CalibrationStep.place => robotSeen,
        CalibrationStep.size => _validSize(_sizeM),
        CalibrationStep.station => true, // may be skipped (G1, G2)
        CalibrationStep.verify => false,
      };

  void next() {
    if (!canGoNext) {
      return;
    }
    _step = CalibrationStep.values[_step.index + 1];
    _notify();
  }

  void back() {
    if (_step.index > 0) {
      _step = CalibrationStep.values[_step.index - 1];
      _notify();
    }
  }

  static bool _validSize(double m) =>
      m >= CalibrationLimits.minMarkerSizeM &&
      m <= CalibrationLimits.maxMarkerSizeM;

  /// Sets the marker side from the text field (centimetres, "10,0").
  /// Returns false when the value is not a number in range.
  bool setMarkerSizeText(String text) {
    final double? cm = double.tryParse(text.trim().replaceAll(',', '.'));
    if (cm == null || !_validSize(cm / 100)) {
      return false;
    }
    final double m = cm / 100;
    if (m != _sizeM) {
      _sizeM = m;
      // Poses scale with the marker size: restart the analysis and forget
      // values measured with the old size.
      _generation++;
      _recent.clear();
      _stationPoint = null;
      _stationMarker = null;
      _verifyFrame = null;
      _verifyStart = null;
      _measuredM = null;
      _starting = null;
      _closeAnalyzer();
      _notify();
    }
    return true;
  }

  void setFace(MarkerFace face) {
    if (face != _face) {
      _face = face;
      _verifyFrame = null;
      _verifyStart = null;
      _measuredM = null;
      _notify();
    }
  }

  /// T6: records the docked robot's marker position (median of the last
  /// [averageOver]) and the station marker. Needs both in view.
  bool recordStation() {
    final Vec3? robot = _median(MarkerIds.robot);
    final Vec3? station = _median(MarkerIds.station);
    if (!robotSeen || !stationSeen || robot == null || station == null) {
      return false;
    }
    _stationPoint = robot;
    _stationMarker = station;
    _notify();
    return true;
  }

  /// Starts the 1,00 m check at the robot's current position.
  bool startVerify() {
    final MarkerPose? pose = _latestPose(MarkerIds.robot);
    final Vec3? robot = _median(MarkerIds.robot);
    if (!robotSeen || pose == null || robot == null) {
      return false;
    }
    final FloorFrame frame = FloorFrame.fromPose(pose, _face);
    _verifyFrame = frame;
    _verifyStart = frame.toFloor(robot);
    _measuredM = 0;
    _notify();
    return true;
  }

  /// Saves and returns the calibration.
  Future<Calibration> save() async {
    final double? measured = _measuredM;
    final Calibration c = Calibration(
      savedAt: _now(),
      robotMarkerSizeM: _sizeM,
      face: _face,
      horizontalFovDeg: _fov,
      stationPoint: _stationPoint,
      stationMarker: _stationMarker,
      verifiedDistanceM:
          measured != null && verifyStarted && measured > 0 ? measured : null,
    );
    await store.save(c);
    return c;
  }

  /// Distance the station marker moved compared with [c], metres, from the
  /// current view; null when it cannot be told.
  double? stationShift(Calibration c) {
    final Vec3? was = c.stationMarker;
    final Vec3? now = _median(MarkerIds.station);
    if (was == null || now == null) {
      return null;
    }
    return (now - was).length;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _closeAnalyzer();
    unawaited(camera.stopFrameStream());
    super.dispose();
  }
}

/// "0,98 m" style text for the check.
String formatMeasured(double m) =>
    '${(math.max(0, m)).toStringAsFixed(2).replaceAll('.', ',')} m';

/// The station point is usable for G3/G4 while the station marker has not
/// moved more than [CalibrationLimits.stationShiftM].
bool stationStillValid(double? shiftM) =>
    shiftM == null || shiftM <= CalibrationLimits.stationShiftM;
