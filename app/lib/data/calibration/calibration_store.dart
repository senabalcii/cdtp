import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/calibration/calibration.dart';

/// Keeps the last calibration on the device (MD-7).
abstract class CalibrationStore {
  Future<Calibration?> load();

  Future<void> save(Calibration calibration);
}

/// Stores the calibration as JSON. Never throws.
class SharedPreferencesCalibrationStore implements CalibrationStore {
  const SharedPreferencesCalibrationStore();

  static const String key = 'calibration';

  @override
  Future<Calibration?> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return Calibration.decode(prefs.getString(key));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Calibration calibration) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, calibration.encode());
    } catch (_) {
      // A lost calibration is redone on S3.
    }
  }
}

/// In-memory store for tests.
class MemoryCalibrationStore implements CalibrationStore {
  MemoryCalibrationStore([this.value]);

  Calibration? value;

  @override
  Future<Calibration?> load() async => value;

  @override
  Future<void> save(Calibration calibration) async => value = calibration;
}
