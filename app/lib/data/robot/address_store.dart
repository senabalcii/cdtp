import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the last robot address the user connected to (MD-3).
abstract class AddressStore {
  Future<String?> load();

  Future<void> save(String address);
}

/// Stores the address on the device. Never throws: storage problems must not
/// block connecting to the robot.
class SharedPreferencesAddressStore implements AddressStore {
  const SharedPreferencesAddressStore();

  static const String key = 'robot_address';

  @override
  Future<String?> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(String address) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, address);
    } catch (_) {
      // Ignored on purpose; see class comment.
    }
  }
}

/// In-memory store for tests.
class MemoryAddressStore implements AddressStore {
  MemoryAddressStore([this.value]);

  String? value;

  @override
  Future<String?> load() async => value;

  @override
  Future<void> save(String address) async {
    value = address;
  }
}
