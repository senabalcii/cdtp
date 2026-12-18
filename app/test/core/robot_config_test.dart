import 'package:cdtp_app/core/robot_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a BLE target survives the round trip through its address', () {
    const BleTarget t =
        BleTarget(deviceId: 'AA:BB:CC:DD:EE:01', deviceName: 'CDTP Robot');
    final Uri? back = parseRobotAddress(t.toUri().toString());
    final BleTarget r = BleTarget.fromUri(back!)!;
    expect(r.deviceId, 'AA:BB:CC:DD:EE:01');
    expect(r.deviceName, 'CDTP Robot');
    expect(describeRobotAddress(back.toString()),
        'CDTP Robot · AA:BB:CC:DD:EE:01');
  });

  test('demo robot: "demo" and ble://demo', () {
    expect(parseRobotAddress('demo'), demoRobotAddress);
    expect(parseRobotAddress('ble://demo'), demoRobotAddress);
  });

  test('no defaults and no Wi-Fi addresses', () {
    for (final String bad in <String>[
      '',
      '   ',
      'ble://robot',
      'ble://robot?id=',
      'ble://robot?id=a b',
      'ble://other?id=X',
      'ws://10.0.0.5:9000/telemetry',
      '10.0.0.5:9000',
    ]) {
      expect(parseRobotAddress(bad), isNull, reason: bad);
    }
  });
}
