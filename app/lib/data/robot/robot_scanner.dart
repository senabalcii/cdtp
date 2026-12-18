import 'dart:async';

import 'package:universal_ble/universal_ble.dart';

import '../../core/robot_config.dart';
import 'robot_protocol.dart';

/// A Bluetooth LE device seen while scanning for the robot.
class ScannedRobot {
  const ScannedRobot({
    required this.id,
    this.name,
    this.rssi,
    this.services = const <String>[],
  });

  final String id;
  final String? name;
  final int? rssi;

  /// Service UUIDs in the advertisement (lower case).
  final List<String> services;
}

/// Finds Bluetooth LE devices for the settings screen (ADR-016).
abstract class RobotScanner {
  /// Asks for the Bluetooth permissions and checks the radio. Returns a
  /// message for the user when scanning is not possible, else null.
  Future<String?> prepare();

  /// Scans for [RobotConfig.scanDuration]; each sighting is reported.
  /// With [onlyRobots], only devices advertising the robot's service.
  Stream<ScannedRobot> scan({bool onlyRobots = true});

  Future<void> stop();
}

class BleRobotScanner implements RobotScanner {
  const BleRobotScanner();

  @override
  Future<String?> prepare() async {
    try {
      await UniversalBle.requestPermissions();
    } catch (_) {
      return 'Bluetooth izni verilmedi. Ayarlar\'dan uygulamaya Bluetooth '
          'izni verin.';
    }
    final AvailabilityState state =
        await UniversalBle.getBluetoothAvailabilityState();
    return switch (state) {
      AvailabilityState.poweredOn => null,
      AvailabilityState.poweredOff => 'Bluetooth kapalı. Açıp tekrar deneyin.',
      AvailabilityState.unauthorized =>
        'Bluetooth izni yok. Ayarlar\'dan izin verin.',
      AvailabilityState.unsupported => 'Bu cihaz Bluetooth LE desteklemiyor.',
      _ => null,
    };
  }

  @override
  Stream<ScannedRobot> scan({bool onlyRobots = true}) {
    late final StreamController<ScannedRobot> out;
    StreamSubscription<BleDevice>? sub;
    Timer? timer;
    Future<void> finish() async {
      timer?.cancel();
      await sub?.cancel();
      try {
        await UniversalBle.stopScan();
      } catch (_) {
        // Not scanning any more.
      }
      if (!out.isClosed) {
        await out.close();
      }
    }

    out = StreamController<ScannedRobot>(
      onListen: () async {
        sub = UniversalBle.scanStream.listen((BleDevice d) {
          if (!out.isClosed) {
            out.add(ScannedRobot(
              id: d.deviceId,
              name: d.name,
              rssi: d.rssi,
              services: <String>[for (final String s in d.services) s.toLowerCase()],
            ));
          }
        });
        timer = Timer(RobotConfig.scanDuration, () => unawaited(finish()));
        try {
          await UniversalBle.startScan(
            scanFilter: onlyRobots
                ? ScanFilter(withServices: <String>[RobotGatt.service])
                : null,
          );
        } catch (e) {
          if (!out.isClosed) {
            out.addError(e);
          }
          await finish();
        }
      },
      onCancel: finish,
    );
    return out.stream;
  }

  @override
  Future<void> stop() => UniversalBle.stopScan();
}
