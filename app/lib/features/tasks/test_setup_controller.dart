import 'package:flutter/foundation.dart';

import '../../domain/link/link_monitor.dart';
import '../../domain/task/test_task.dart';

/// Task choice on S2 / S2b: selected task, expected direction (G2) and the
/// calibration state (set by MD-7).
class TestSetupController extends ChangeNotifier {
  TestSetupController({CalibrationStatus calibration = CalibrationStatus.none})
      : _calibration = calibration;

  TaskKind? _task;
  ExpectedDirection? _direction;
  CalibrationStatus _calibration;

  TaskKind? get task => _task;
  ExpectedDirection? get direction => _direction;
  CalibrationStatus get calibration => _calibration;

  void select(TaskKind task) {
    if (task != _task) {
      _task = task;
      notifyListeners();
    }
  }

  void setDirection(ExpectedDirection? direction) {
    if (direction != _direction) {
      _direction = direction;
      notifyListeners();
    }
  }

  /// Called when a test has started: the G2 direction is chosen again for
  /// every run, so the previous choice never acts as a default (ADR-009).
  void onTestStarted() => setDirection(null);

  void setCalibration(CalibrationStatus calibration) {
    _calibration = calibration;
    notifyListeners();
  }

  /// Why [task] (default: the selected one) cannot start with the link in
  /// [link], or null when it can.
  StartBlock? blockFor(LinkStatus link, {TaskKind? task}) => startBlockFor(
        linkUsable: isLinkUsable(link),
        task: task ?? _task,
        direction: _direction,
        calibration: _calibration,
      );
}

/// Telemetry is arriving: connected, or late but not yet lost.
bool isLinkUsable(LinkStatus status) =>
    status == LinkStatus.connected || status == LinkStatus.weak;
