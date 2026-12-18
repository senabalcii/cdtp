import 'dart:convert';

import '../../core/spec_config.dart';
import 'robot_messages.dart';

/// Translates between the robot's wire format and the app's messages.
///
/// The robot-side message format belongs to the robot team. This is the
/// single place to adapt it (ADR-008); the rest of the app only sees
/// [RobotMessage]s. The app never asks the robot to move (spec 5.1), so the
/// only thing it can send is a liveness / clock-sync request.
abstract class RobotProtocol {
  /// Decodes one frame. Returns null when the frame only updated state
  /// that is reported later. Throws [ProtocolException] when not valid.
  RobotMessage? decode(String frame);

  /// Encodes a liveness / clock-sync request carrying the app time.
  String encodePing(int appTimeMs);

  /// Forgets per-connection state (a new connection starts).
  void reset() {}
}

/// The robot's Bluetooth LE GATT layout, as given by the robot team
/// (18.12.2026, ADR-016): one service, one characteristic per value, each
/// value UTF-8 text, `NA` when not measured.
abstract final class RobotGatt {
  static const String _base = '-8e6c-4a9f-9c48-7e83b16f4d20';
  static const String service = '3c4a0001$_base';
  static const String command = '3c4a0002$_base';
  static const String gloveLink = '3c4a0003$_base';
  static const String batteryVoltage = '3c4a0004$_base';
  static const String tilt = '3c4a0005$_base';
  static const String charging = '3c4a0006$_base';
  static const String acceptedPackets = '3c4a0007$_base';
  static const String uptimeMs = '3c4a0008$_base';
  static const String lastPacketAgeMs = '3c4a0009$_base';

  /// Characteristics the app reads and subscribes to.
  static const List<String> values = <String>[
    command,
    gloveLink,
    batteryVoltage,
    tilt,
    charging,
    acceptedPackets,
    uptimeMs,
    lastPacketAgeMs,
  ];

  /// The uptime is sent about once a second, so each update is one
  /// telemetry tick (1 Hz, Ö4-1).
  static const String tick = uptimeMs;

  /// One characteristic value as a frame for [RobotProtocol.decode].
  static String frame(String characteristic, List<int> bytes) =>
      '$_framePrefix${characteristic.toLowerCase()}=${utf8.decode(bytes, allowMalformed: true)}';

  static const String _framePrefix = 'gatt:';
}

/// The app's adapter: the robot's GATT text values (real robot and
/// `tools/mock_robot`), and the placeholder JSON the in-app demo robot and
/// the tests use.
class RobotAdapter implements RobotProtocol {
  RobotAdapter({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  /// Last value of each GATT field and when it came.
  final Map<String, (String, DateTime)> _fields = <String, (String, DateTime)>{};
  bool? _lastCharging;

  @override
  void reset() {
    _fields.clear();
    _lastCharging = null;
  }

  @override
  RobotMessage? decode(String frame) {
    if (frame.startsWith(RobotGatt._framePrefix)) {
      return _gatt(frame.substring(RobotGatt._framePrefix.length));
    }
    return parseRobotMessage(frame);
  }

  @override
  String encodePing(int appTimeMs) =>
      jsonEncode(<String, Object>{'type': 'ping', 't_ms': appTimeMs});

  RobotMessage? _gatt(String body) {
    final int eq = body.indexOf('=');
    if (eq <= 0) {
      throw const ProtocolException('GATT frame without a value');
    }
    final String uuid = body.substring(0, eq);
    final String value = body.substring(eq + 1).trim();
    if (!RobotGatt.values.contains(uuid)) {
      return UnknownMessage(uuid);
    }
    final DateTime now = _now();
    _fields[uuid] = (value, now);
    switch (uuid) {
      case RobotGatt.command:
        return GloveMessage(command: _command(value));
      case RobotGatt.gloveLink:
        return GloveMessage(link: _link(value));
      case RobotGatt.charging:
        // Charging starts are passed on when they arrive; the robot sends
        // the change at once.
        final bool? charging = _bool(value);
        final bool started = charging == true && _lastCharging == false;
        if (charging != null) {
          _lastCharging = charging;
        }
        if (started) {
          return RobotEventMessage(
              name: RobotNames.chargingStarted,
              robotTimeMs: _int(_fresh(RobotGatt.uptimeMs, now)) ?? 0);
        }
        return null;
      case RobotGatt.tick:
        final int? uptime = _int(value);
        if (uptime == null) {
          throw ProtocolException('uptime "$value" is not a number');
        }
        return TelemetryMessage(
          robotTimeMs: uptime,
          batteryVoltage: _double(_fresh(RobotGatt.batteryVoltage, now)),
          tiltDeg: _double(_fresh(RobotGatt.tilt, now)),
          charging: _bool(_fresh(RobotGatt.charging, now)),
          command: _command(_fresh(RobotGatt.command, now)),
          gloveLink: _link(_fresh(RobotGatt.gloveLink, now)),
          acceptedPackets: _int(_fresh(RobotGatt.acceptedPackets, now)),
          lastPacketAgeMs: _int(_fresh(RobotGatt.lastPacketAgeMs, now)),
        );
      default:
        return null;
    }
  }

  /// A field's value if it was updated recently enough to be current; the
  /// robot sends every field about once a second.
  String? _fresh(String uuid, DateTime now) {
    final (String, DateTime)? f = _fields[uuid];
    if (f == null || now.difference(f.$2) > SpecConfig.linkLostAfter) {
      return null;
    }
    return f.$1;
  }

  /// `NA` (or anything unreadable) means "not measured".
  static bool _na(String? v) => v == null || v.isEmpty || v.toUpperCase() == 'NA';

  static int? _int(String? v) => _na(v) ? null : int.tryParse(v!);

  static double? _double(String? v) =>
      _na(v) ? null : double.tryParse(v!.replaceAll(',', '.'));

  /// Charging state. The robot team has not fixed its values yet; these
  /// spellings are accepted until they do (docs/ekip-talepleri.md).
  static bool? _bool(String? v) {
    if (_na(v)) {
      return null;
    }
    return switch (v!.toUpperCase()) {
      '1' || 'TRUE' || 'ON' || 'YES' || 'CHARGING' => true,
      '0' || 'FALSE' || 'OFF' || 'NO' || 'NOT_CHARGING' || 'IDLE' => false,
      _ => null,
    };
  }

  static GloveCommand? _command(String? v) => switch (v?.toUpperCase()) {
        'STOP' => GloveCommand.stop,
        'FORWARD' => GloveCommand.forward,
        'BACKWARD' => GloveCommand.backward,
        'LEFT' => GloveCommand.left,
        'RIGHT' => GloveCommand.right,
        _ => null,
      };

  static GloveLink? _link(String? v) => switch (v?.toUpperCase()) {
        'LINK_OK' => GloveLink.ok,
        'LINK_LOST' => GloveLink.lost,
        'SENSOR_INVALID' => GloveLink.sensorInvalid,
        'WAIT_NEUTRAL' => GloveLink.waitNeutral,
        _ => null,
      };
}

/// The placeholder JSON only (tests that need no GATT state).
class JsonRobotProtocol implements RobotProtocol {
  const JsonRobotProtocol();

  @override
  RobotMessage decode(String frame) => parseRobotMessage(frame);

  @override
  String encodePing(int appTimeMs) =>
      jsonEncode(<String, Object>{'type': 'ping', 't_ms': appTimeMs});

  @override
  void reset() {}
}
