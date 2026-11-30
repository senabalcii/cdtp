import 'dart:convert';

import 'robot_messages.dart';

/// Translates between the robot's wire format and the app's messages.
///
/// The robot-side message format belongs to the electronics team. This is the
/// single place to adapt when it is agreed (ADR-008); the rest of the app only
/// sees [RobotMessage]s. The app never asks the robot to move (spec 5.1), so
/// the only thing it can send is a liveness / clock-sync request.
abstract class RobotProtocol {
  /// Decodes one text frame. Throws [ProtocolException] when it is not valid.
  RobotMessage decode(String frame);

  /// Encodes a liveness / clock-sync request carrying the app time.
  String encodePing(int appTimeMs);
}

/// Placeholder JSON format used with `tools/mock_robot` until the real robot
/// format is known.
class JsonRobotProtocol implements RobotProtocol {
  const JsonRobotProtocol();

  @override
  RobotMessage decode(String frame) => parseRobotMessage(frame);

  @override
  String encodePing(int appTimeMs) =>
      jsonEncode(<String, Object>{'type': 'ping', 't_ms': appTimeMs});
}
