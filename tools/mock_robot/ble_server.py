"""Bluetooth LE mock of the robot's ESP32 (ADR-016).

Copies the robot team's GATT layout (18.12.2026): one service, one
characteristic per value, each value UTF-8 text, `NA` when not measured.
Values are sent about once a second, and command / link changes at once.
The app needs nothing else to try the whole flow without the robot.

    python mock_robot.py                       # normal, values measured
    python mock_robot.py --scenario charging   # charging starts at 8 s
    python mock_robot.py --na                  # battery/tilt/charging as NA,
                                               # like the robot's firmware today

Press Enter in the terminal to restart the scenario (its clock starts when
the mock starts). Needs `bless` (macOS: CoreBluetooth; Linux/Raspberry Pi:
BlueZ).
"""

from __future__ import annotations

import asyncio
import sys
import threading

import mock_robot as mr

DEVICE_NAME = "CDTP-Mock"
_BASE = "-8e6c-4a9f-9c48-7e83b16f4d20"
SERVICE_UUID = "3c4a0001" + _BASE
COMMAND = "3c4a0002" + _BASE
GLOVE_LINK = "3c4a0003" + _BASE
BATTERY_V = "3c4a0004" + _BASE
TILT = "3c4a0005" + _BASE
CHARGING = "3c4a0006" + _BASE
ACCEPTED = "3c4a0007" + _BASE
UPTIME_MS = "3c4a0008" + _BASE
PACKET_AGE_MS = "3c4a0009" + _BASE

VALUES = [COMMAND, GLOVE_LINK, BATTERY_V, TILT, CHARGING, ACCEPTED, UPTIME_MS, PACKET_AGE_MS]

GLOVE_RATE_HZ = 20  # glove packets per second (ESP-NOW), for the counter


def command_at(scenario: str, t: float) -> str:
    """Glove command the robot has received at scenario time t."""
    if scenario == "drive" and 3.0 <= t < 13.0:
        return "FORWARD"
    if scenario == "turn" and 3.0 <= t < 6.0:
        return "LEFT"
    return "STOP"


def glove_link_at(scenario: str, t: float) -> str:
    """The `dropout` scenario also loses the glove for 3 s every 15 s."""
    if scenario == "dropout" and 5.0 <= (t % 15.0) < 8.0:
        return "LINK_LOST"
    return "LINK_OK"


class SimState:
    """Latest robot state from the browser simulator (tools/robot_sim):
    the glove command being driven, tilt, charging, fallen."""

    def __init__(self) -> None:
        self.command = "STOP"
        self.glove_link = "LINK_OK"
        self.tilt = 0.0
        self.charging = False
        self.fallen = False

    def update(self, msg: dict) -> None:
        self.command = str(msg.get("command", self.command))
        self.glove_link = str(msg.get("glove_link", self.glove_link))
        self.tilt = float(msg.get("tilt", self.tilt))
        self.charging = bool(msg.get("charging", self.charging))
        self.fallen = bool(msg.get("fallen", self.fallen))


class BleMockRobot:
    """Produces the characteristic values. [server] is a started
    `BlessServer`, or a stand-in with `get_characteristic` and
    `update_value` in tests."""

    def __init__(self, server, scenario: str, period_s: float = 1.0, na: bool = False,
                 sim: SimState | None = None) -> None:
        self.server = server
        self.sim = sim
        self.scenario = scenario
        self.period_s = period_s
        self.na = na
        self.state = mr.RobotState(scenario=scenario)
        self.accepted = 0
        self.last: dict[str, str] = {}

    def restart(self) -> None:
        self.state = mr.RobotState(scenario=self.scenario)
        self.accepted = 0
        self.last.clear()

    def values(self, t: float) -> dict[str, str]:
        s = self.state
        s.tick(t)
        link = glove_link_at(self.scenario, t)
        if link == "LINK_OK":
            self.accepted = int(t * GLOVE_RATE_HZ)
        values = {
            COMMAND: command_at(self.scenario, t),
            GLOVE_LINK: link,
            BATTERY_V: "NA" if self.na else f"{10.5 + 2.1 * s.battery_percent / 100.0:.2f}",
            TILT: "NA" if self.na else f"{s.tilt_deg:.1f}",
            CHARGING: "NA" if self.na else ("1" if s.charging else "0"),
            ACCEPTED: str(self.accepted),
            UPTIME_MS: str(s.t_ms()),
            PACKET_AGE_MS: "NA" if link != "LINK_OK" else str(20 + int(s.rng.uniform(0, 60))),
        }
        if self.sim is not None:
            values.update(self._from_sim())
            link = values[GLOVE_LINK]
            values[PACKET_AGE_MS] = "NA" if link != "LINK_OK" else values[PACKET_AGE_MS]
        if self.scenario == "malformed" and s.seq % 5 == 0:
            values[UPTIME_MS] = "BROKEN"
        return values

    def _from_sim(self) -> dict[str, str]:
        sim = self.sim
        return {
            COMMAND: sim.command,
            GLOVE_LINK: sim.glove_link,
            TILT: "NA" if self.na else f"{sim.tilt:.1f}",
            CHARGING: "NA" if self.na else ("1" if sim.charging else "0"),
        }

    def notify(self, uuid: str, value: str) -> None:
        char = self.server.get_characteristic(uuid)
        char.value = bytearray(value.encode("utf-8"))
        self.server.update_value(SERVICE_UUID, uuid)
        self.last[uuid] = value

    def quick_values(self, t: float) -> dict[str, str]:
        """Values sent as soon as they change, between the 1 Hz rounds."""
        if self.sim is not None:
            values = self._from_sim()
            del values[TILT]
            return values
        charging = mr.charging_at(self.scenario, t) if self.scenario in mr.CHARGE_EVENTS else False
        return {
            COMMAND: command_at(self.scenario, t),
            GLOVE_LINK: glove_link_at(self.scenario, t),
            CHARGING: "NA" if self.na else ("1" if charging else "0"),
        }

    async def run(self) -> None:
        """Every value once a period (the uptime last, as the tick), and a
        command, link or charging change as soon as it happens."""
        loop = asyncio.get_running_loop()
        next_full = loop.time()
        while True:
            t = self.state.elapsed()
            silent = mr.is_silent(self.scenario, t)
            if loop.time() >= next_full:
                values = self.values(t)
                next_full += self.period_s
                order = VALUES
            else:
                values = self.quick_values(t)
                order = [u for u in values if self.last.get(u) != values[u]]
            if not silent:
                for uuid in order:
                    self.notify(uuid, values[uuid])
                    # Give the radio time between notifications.
                    await asyncio.sleep(0.005)
            await asyncio.sleep(0.05)


SIM_DIR = __import__("pathlib").Path(__file__).resolve().parent.parent / "robot_sim"
SIM_HTTP_PORT = 8000
SIM_WS_PORT = 8766


def start_sim_servers(sim: SimState, http_port: int = SIM_HTTP_PORT, ws_port: int = SIM_WS_PORT):
    """Serves tools/robot_sim on http://localhost:<http_port> and takes its
    state on ws://localhost:<ws_port>. Returns (http server, ws serve)."""
    import functools
    import http.server
    import json

    import websockets

    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *args):  # no request log in the terminal
            pass

    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", http_port),
                                            functools.partial(Quiet, directory=str(SIM_DIR)))
    threading.Thread(target=httpd.serve_forever, daemon=True).start()

    async def on_client(ws):
        async for raw in ws:
            try:
                msg = json.loads(raw)
            except ValueError:
                continue
            if isinstance(msg, dict):
                sim.update(msg)

    return httpd, websockets.serve(on_client, "127.0.0.1", ws_port)


async def run_ble(scenario: str, period_s: float, na: bool = False, sim_mode: bool = False) -> None:
    from bless import (  # imported here: the WS mode and its tests do not need it
        BlessServer,
        GATTAttributePermissions,
        GATTCharacteristicProperties,
    )

    loop = asyncio.get_running_loop()
    server = BlessServer(name=DEVICE_NAME, loop=loop)
    sim = SimState() if sim_mode else None
    robot = BleMockRobot(server, scenario, period_s, na, sim)
    # A read gets the last notified value ("NA" before the first round).
    server.read_request_func = lambda characteristic, **_: characteristic.value or bytearray(b"NA")
    await server.add_new_service(SERVICE_UUID)
    for uuid in VALUES:
        # No initial value: CoreBluetooth only allows a cached value on
        # read-only characteristics, and these also notify.
        await server.add_new_characteristic(
            SERVICE_UUID, uuid,
            GATTCharacteristicProperties.read | GATTCharacteristicProperties.notify,
            None, GATTAttributePermissions.readable)
    await server.start()
    print(f"Mock robot '{scenario}' advertising over Bluetooth LE as '{DEVICE_NAME}'"
          f"{' (battery, tilt, charging = NA)' if na else ''}.", flush=True)
    print("In the app: Bağlantı ayarları → Robotu tara → choose it.", flush=True)
    ws_server = None
    if sim is not None:
        httpd, ws_serve = start_sim_servers(sim)
        ws_server = await ws_serve
        print(f"Simulator: open http://localhost:{SIM_HTTP_PORT} in the browser.", flush=True)
    else:
        print("Press Enter to restart the scenario.", flush=True)

    def stdin_loop() -> None:
        for _ in sys.stdin:
            loop.call_soon_threadsafe(robot.restart)
            print("Scenario restarted.", flush=True)

    threading.Thread(target=stdin_loop, daemon=True).start()
    try:
        await robot.run()
    finally:
        if ws_server is not None:
            ws_server.close()
        await server.stop()
