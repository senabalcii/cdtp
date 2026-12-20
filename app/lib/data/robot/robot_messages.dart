import 'dart:convert';

/// Messages the app understands. How they are encoded on the wire is
/// decided by the robot team; see `robot_protocol.dart` (ADR-008).
sealed class RobotMessage {
  const RobotMessage();
}

/// First message after the connection opens.
class HelloMessage extends RobotMessage {
  const HelloMessage({
    required this.robotId,
    required this.firmware,
    required this.protocol,
  });

  final String robotId;
  final String firmware;
  final String protocol;
}

/// 1 Hz telemetry. Values the robot does not measure (yet) are null and
/// shown as "Ölçülmüyor", never as 0 (ADR-016).
class TelemetryMessage extends RobotMessage {
  const TelemetryMessage({
    this.seq,
    required this.robotTimeMs,
    this.batteryPercent,
    this.charging,
    this.tiltDeg,
    this.batteryVoltage,
    this.yawDeg,
    this.state,
    this.command,
    this.gloveLink,
    this.acceptedPackets,
    this.lastPacketAgeMs,
  });

  /// Message counter, when the robot sends one (lost-message count).
  final int? seq;

  /// Robot clock: milliseconds since it started.
  final int robotTimeMs;
  final int? batteryPercent;
  final bool? charging;
  final double? tiltDeg;
  final double? batteryVoltage;
  final double? yawDeg;
  final String? state;

  /// Last command the robot received from the glove.
  final GloveCommand? command;

  /// Glove–robot link as the robot reports it (not the phone's link).
  final GloveLink? gloveLink;

  /// Glove packets the robot has accepted since it started.
  final int? acceptedPackets;

  /// Age of the last accepted glove packet, ms.
  final int? lastPacketAgeMs;
}

/// Command the robot received from the glove. It says what was asked, not
/// what the robot did; the camera measures the motion.
enum GloveCommand {
  stop('Dur'),
  forward('İleri'),
  backward('Geri'),
  left('Sola dön'),
  right('Sağa dön');

  const GloveCommand(this.label);

  final String label;
}

/// Glove–robot link state reported by the robot.
enum GloveLink {
  ok('Bağlı'),
  lost('Bağlantı yok'),
  sensorInvalid('Sensör verisi geçersiz'),
  waitNeutral('Nötr konum bekleniyor');

  const GloveLink(this.label);

  final String label;
}

/// A glove command or glove-link change, passed on at once (between
/// telemetry ticks).
class GloveMessage extends RobotMessage {
  const GloveMessage({this.command, this.link});

  final GloveCommand? command;
  final GloveLink? link;
}

/// Names the adapter gives to robot events and states (ADR-008); the rest
/// of the app compares against these, never against raw strings.
abstract final class RobotNames {
  static const String chargingStarted = 'charging_started';
  static const String fallenState = 'fallen';
}

/// Instant event, e.g. `charging_started` (robot team format).
class RobotEventMessage extends RobotMessage {
  const RobotEventMessage({required this.name, required this.robotTimeMs});

  final String name;
  final int robotTimeMs;
}

/// Answer to a ping: echoes the app's timestamp and adds the robot clock.
class PongMessage extends RobotMessage {
  const PongMessage({required this.echoMs, this.robotTimeMs});

  final int echoMs;
  final int? robotTimeMs;
}

/// A well-formed message of a type this app version does not know.
class UnknownMessage extends RobotMessage {
  const UnknownMessage(this.type);

  final String type;
}

/// Raised for text that is not a valid protocol message.
class ProtocolException implements Exception {
  const ProtocolException(this.message);

  final String message;

  @override
  String toString() => 'ProtocolException: $message';
}

/// Decodes the placeholder JSON format used with tools/mock_robot. Throws [ProtocolException] when the text
/// is not JSON, not an object, or a known message misses a required field.
RobotMessage parseRobotMessage(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException catch (e) {
    throw ProtocolException('invalid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const ProtocolException('message is not a JSON object');
  }
  final Map<String, Object?> m = decoded;
  final Object? type = m['type'];
  if (type is! String) {
    throw const ProtocolException('missing "type"');
  }
  switch (type) {
    case 'hello':
      return HelloMessage(
        robotId: _string(m, 'robot_id'),
        firmware: _string(m, 'fw'),
        protocol: _string(m, 'proto'),
      );
    case 'telemetry':
      final Object? battery = m['battery'];
      if (battery is! Map<String, Object?>) {
        throw const ProtocolException('telemetry without "battery"');
      }
      return TelemetryMessage(
        seq: _int(m, 'seq'),
        robotTimeMs: _int(m, 't_ms'),
        batteryPercent: _int(battery, 'percent'),
        charging: _bool(battery, 'charging'),
        tiltDeg: _double(m, 'tilt_deg'),
        batteryVoltage: _optionalDouble(battery, 'voltage'),
        yawDeg: _optionalDouble(m, 'yaw_deg'),
        state: _optionalString(m, 'state'),
      );
    case 'event':
      return RobotEventMessage(
        name: _string(m, 'name'),
        robotTimeMs: _int(m, 't_ms'),
      );
    case 'pong':
      return PongMessage(
        echoMs: _int(m, 't_ms'),
        robotTimeMs: _optionalInt(m, 'robot_t_ms'),
      );
    default:
      return UnknownMessage(type);
  }
}

String _string(Map<String, Object?> m, String key) {
  final Object? v = m[key];
  if (v is String) {
    return v;
  }
  throw ProtocolException('"$key" must be a string');
}

String? _optionalString(Map<String, Object?> m, String key) {
  final Object? v = m[key];
  return v is String ? v : null;
}

int _int(Map<String, Object?> m, String key) {
  final int? v = _optionalInt(m, key);
  if (v == null) {
    throw ProtocolException('"$key" must be an integer');
  }
  return v;
}

int? _optionalInt(Map<String, Object?> m, String key) {
  final Object? v = m[key];
  if (v is int) {
    return v;
  }
  if (v is double && v == v.roundToDouble()) {
    return v.toInt();
  }
  return null;
}

double _double(Map<String, Object?> m, String key) {
  final double? v = _optionalDouble(m, key);
  if (v == null) {
    throw ProtocolException('"$key" must be a number');
  }
  return v;
}

double? _optionalDouble(Map<String, Object?> m, String key) {
  final Object? v = m[key];
  return v is num ? v.toDouble() : null;
}

bool _bool(Map<String, Object?> m, String key) {
  final Object? v = m[key];
  if (v is bool) {
    return v;
  }
  throw ProtocolException('"$key" must be true or false');
}
