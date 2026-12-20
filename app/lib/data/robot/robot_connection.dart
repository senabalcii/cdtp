import 'dart:async';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart';

import '../../core/robot_config.dart';
import 'robot_protocol.dart';

/// An open link to the robot. The app never sends motion commands; the
/// only thing it may send is `RobotProtocol.encodePing`.
abstract class RobotConnection {
  /// Frames from the robot for `RobotProtocol.decode`. Completes when the
  /// connection closes.
  Stream<String> get incoming;

  void sendText(String text);

  Future<void> close();
}

/// Opens a connection to the robot at [uri] or throws.
typedef RobotConnector = Future<RobotConnection> Function(Uri uri);

/// Default connector: Bluetooth LE (ADR-016). Connects to the device chosen
/// in the settings, reads the value characteristics of the robot's service
/// once, then subscribes to their notifications.
Future<RobotConnection> connectBle(Uri uri) async {
  final BleTarget? target = BleTarget.fromUri(uri);
  if (target == null) {
    throw ArgumentError.value(uri, 'uri', 'not a Bluetooth robot address');
  }
  final String id = target.deviceId;
  await UniversalBle.connect(id, timeout: RobotConfig.connectTimeout);
  try {
    await UniversalBle.discoverServices(id, timeout: RobotConfig.connectTimeout);
    try {
      await UniversalBle.requestMtu(id, RobotConfig.bleMtu);
    } catch (_) {
      // Best effort: the values are short.
    }
    final _BleRobotConnection connection = _BleRobotConnection(id);
    await connection._start();
    return connection;
  } catch (_) {
    unawaited(UniversalBle.disconnect(id).catchError((Object _) {}));
    rethrow;
  }
}

class _BleRobotConnection implements RobotConnection {
  _BleRobotConnection(this.deviceId);

  final String deviceId;
  final StreamController<String> _out = StreamController<String>();
  final List<StreamSubscription<Object?>> _subs =
      <StreamSubscription<Object?>>[];
  bool _closed = false;

  @override
  Stream<String> get incoming => _out.stream;

  void _emit(String characteristic, List<int> bytes) {
    if (!_closed) {
      _out.add(RobotGatt.frame(characteristic, bytes));
    }
  }

  Future<void> _start() async {
    _subs.add(UniversalBle.connectionStream(deviceId).listen((bool up) {
      if (!up) {
        unawaited(close());
      }
    }));
    for (final String c in RobotGatt.values) {
      _subs.add(UniversalBle.characteristicValueStream(
        deviceId,
        c,
        serviceId: RobotGatt.service,
      ).listen((Uint8List bytes) => _emit(c, bytes)));
    }
    for (final String c in RobotGatt.values) {
      // First value by READ, so the screen is filled before the first
      // notification. Not for the tick: iOS also reports a read as a
      // notification, which would count one tick twice.
      if (c != RobotGatt.tick) {
        try {
          _emit(c, await UniversalBle.read(deviceId, RobotGatt.service, c));
        } catch (_) {
          // Not readable: the notifications fill it in.
        }
      }
      await UniversalBle.subscribeNotifications(
          deviceId, RobotGatt.service, c);
    }
  }

  /// The robot has no characteristic for the app to write to, so nothing
  /// is sent (clock sync falls back to receive times).
  @override
  void sendText(String text) {}

  @override
  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    for (final StreamSubscription<Object?> s in _subs) {
      await s.cancel();
    }
    try {
      await UniversalBle.disconnect(deviceId);
    } catch (_) {
      // Already gone.
    }
    await _out.close();
  }
}
