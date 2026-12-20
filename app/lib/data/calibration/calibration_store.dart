import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/calibration/calibration.dart';

/// Keeps the last calibration on the device (MD-7).
abstract class CalibrationStore {
  Future<Calibration?> load();

  Future<void> save(Calibration calibration);
}

/// Stores the calibration under `calibration.*` keys. Never throws.
class SharedPreferencesCalibrationStore implements CalibrationStore {
  const SharedPreferencesCalibrationStore();

  static const String prefix = 'calibration.';

  @override
  Future<Calibration?> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final Map<String, Object?> m = <String, Object?>{
        for (final String k in prefs.getKeys())
          if (k.startsWith(prefix)) k.substring(prefix.length): prefs.get(k),
      };
      return Calibration.fromMap(m);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Calibration calibration) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      for (final String k in prefs.getKeys().toList()) {
        if (k.startsWith(prefix)) {
          await prefs.remove(k);
        }
      }
      for (final MapEntry<String, Object> e in calibration.toMap().entries) {
        final String key = '$prefix${e.key}';
        final Object v = e.value;
        if (v is int) {
          await prefs.setInt(key, v);
        } else if (v is double) {
          await prefs.setDouble(key, v);
        } else if (v is String) {
          await prefs.setString(key, v);
        } else if (v is List<double>) {
          await prefs.setStringList(
              key, <String>[for (final double d in v) d.toString()]);
        }
      }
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
