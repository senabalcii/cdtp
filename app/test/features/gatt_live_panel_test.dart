// MD-18: the robot's GATT values reach the live panel; NA is "Ölçülmüyor";
// the glove command and the glove–robot link are shown, and none of it is
// shown as current once it is older than 2 s.
import 'package:cdtp_app/data/robot/address_store.dart';
import 'package:cdtp_app/data/robot/robot_protocol.dart';
import 'package:cdtp_app/domain/link/link_monitor.dart';
import 'package:cdtp_app/features/connection/robot_link_controller.dart';
import 'package:cdtp_app/features/dashboard/live_panel_state.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_robot.dart';

void main() {
  test('GATT values → panel; NA not measured; glove shown, then stale', () {
    fakeAsync((FakeAsync async) {
      final FakeRobot robot = FakeRobot();
      final RobotLinkController c = RobotLinkController(
          connector: robot.connect, store: MemoryAddressStore());
      c.connect('ble://robot?id=ROBOT-1');
      async.flushMicrotasks();
      robot.last
        ..gatt(RobotGatt.batteryVoltage, 'NA')
        ..gatt(RobotGatt.tilt, 'NA')
        ..gatt(RobotGatt.charging, 'NA')
        ..gatt(RobotGatt.gloveLink, 'LINK_OK')
        ..gatt(RobotGatt.command, 'RIGHT')
        ..gatt(RobotGatt.uptimeMs, '42000');
      async.flushMicrotasks();
      expect(c.status, LinkStatus.connected);

      LivePanelState panel() => LivePanelState.from(
            c.lastTelemetry,
            c.monitor.lastTelemetryAt,
            c.now,
            glove: c.lastGlove,
            gloveAt: c.lastGloveAt,
          );
      LivePanelState p = panel();
      expect(p.batteryText, 'Ölçülmüyor');
      expect(p.tiltText, 'Ölçülmüyor');
      expect(p.chargingMeasured, isFalse);
      expect(p.charging, isFalse);
      expect(p.gloveText, 'Sağa dön komutu alındı');
      expect(p.gloveLinkText, 'Bağlı');
      expect(p.gloveLinkLost, isFalse);

      robot.last.gatt(RobotGatt.gloveLink, 'LINK_LOST');
      async.flushMicrotasks();
      p = panel();
      expect(p.gloveLinkLost, isTrue);
      expect(p.gloveText, 'Sağa dön komutu alındı'); // command kept

      // 1 Hz ticks keep the phone link up.
      for (int i = 1; i <= 3; i++) {
        async.elapse(const Duration(seconds: 1));
        robot.last.gatt(RobotGatt.uptimeMs, '${42000 + i * 1000}');
        async.flushMicrotasks();
      }
      expect(c.rateHz, closeTo(1.0, 0.01));
      // The glove values are now 3 s old: not shown as current.
      p = panel();
      expect(p.gloveText, isNull);
      expect(p.gloveLinkText, isNull);

      // Measured values arrive later.
      robot.last
        ..gatt(RobotGatt.tilt, '12.5')
        ..gatt(RobotGatt.batteryVoltage, '11.84')
        ..gatt(RobotGatt.uptimeMs, '46000');
      async.flushMicrotasks();
      p = panel();
      expect(p.tiltText, '12,5°');
      expect(p.tiltWarning, isTrue);
      expect(p.batteryText, '11,84 V');
      expect(clock.now(), isNotNull);
      c.dispose();
    });
  });
}
