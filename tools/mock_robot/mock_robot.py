"""Mock robot WebSocket server for the CDTP mobile app.

Implements docs/protocol.md v0.2 so the app can be developed and tested
without robot hardware: 1 Hz telemetry with yaw, instant charging events,
and ping/pong with the robot clock for clock synchronisation.

The app talks to the robot over Bluetooth LE (ADR-016), so the default
transport is a BLE peripheral with the robot's own GATT layout
(`ble_server.py`, needs `bless`). The WebSocket transport and its JSON
placeholder stay only for the mock's own tests.

Usage:
    python mock_robot.py                      # normal scenario over Bluetooth LE
    python mock_robot.py --scenario dropout   # see --help for all scenarios
    python mock_robot.py --transport ws       # WebSocket on 0.0.0.0:8765 (tests)
"""

from __future__ import annotations

import argparse
import asyncio
import json
import math
import random
import time
from dataclasses import dataclass, field

import websockets
from websockets.asyncio.server import ServerConnection, serve

PROTOCOL_VERSION = "0.2"
PATH = "/telemetry"

SCENARIOS = {
    "normal": "Steady 1 Hz telemetry, robot balancing, small tilt noise.",
    "dropout": "Normal, but every 15 s two messages are skipped: a 3 s gap (tests the 2 s disconnect rule).",
    "malformed": "Every 5th message is invalid JSON; every 7th is valid JSON missing fields.",
    "charging": "Robot is idle, docks at t=6 s; charging starts at exactly t=8.0 s (instant event).",
    "charge_cycle": "Charging starts at 8 s, stops at 14 s, starts again at 18 s (start/stop events).",
    "fall": "Tilt grows from 0 to 60 degrees over 10 s, then state becomes 'fallen'.",
    "turn": "Robot turns in place from yaw 0 to 90 degrees between t=3 s and t=6 s.",
    "drive": "Robot drives forward between t=3 s and t=13 s (about 1 m at 0.1 m/s), then stops.",
}

# Charging transitions per scenario: (scenario time in seconds, event name).
CHARGE_EVENTS: dict[str, list[tuple[float, str]]] = {
    "charging": [(8.0, "charging_started")],
    "charge_cycle": [(8.0, "charging_started"), (14.0, "charging_stopped"), (18.0, "charging_started")],
}


def charging_at(scenario: str, t: float) -> bool:
    """Charging state at scenario time t, derived from the scenario's event timeline."""
    charging = False
    for at, name in CHARGE_EVENTS.get(scenario, []):
        if t >= at:
            charging = name == "charging_started"
    return charging


def yaw_at(scenario: str, t: float) -> float:
    """Ideal (noise-free) yaw in degrees at scenario time t; + = counter-clockwise."""
    if scenario == "turn":
        return 90.0 * min(1.0, max(0.0, (t - 3.0) / 3.0))
    return 0.0


@dataclass
class RobotState:
    """Simulated robot state; advanced by tick() once per telemetry period."""

    scenario: str = "normal"
    robot_id: str = "mock-robot"
    battery_percent: float = 82.0
    charging: bool = False
    tilt_deg: float = 0.0
    yaw_deg: float = 0.0
    state: str = "balancing"
    seq: int = 0
    started_at: float = field(default_factory=time.monotonic)
    rng: random.Random = field(default_factory=lambda: random.Random(42))

    def elapsed(self) -> float:
        return time.monotonic() - self.started_at

    def tick(self, t: float) -> None:
        """Advance the simulation to scenario time t (seconds)."""
        self.seq += 1
        self.yaw_deg = round(yaw_at(self.scenario, t) + self.rng.uniform(-0.3, 0.3), 1)
        if self.scenario in CHARGE_EVENTS:
            self.charging = charging_at(self.scenario, t)
            if self.charging:
                self.state = "charging"
            else:
                self.state = "idle" if t < 6 else "docking"
            self.tilt_deg = 0.0 if self.charging else round(self.rng.uniform(-1.5, 1.5), 1)
        elif self.scenario == "fall":
            self.tilt_deg = round(min(60.0, t * 6.0), 1)
            self.state = "fallen" if t >= 10 else "balancing"
        elif self.scenario in ("turn", "drive"):
            end = 6.0 if self.scenario == "turn" else 13.0
            self.tilt_deg = round(self.rng.uniform(-1.0, 1.0), 1)
            self.state = "moving" if 3.0 <= t < end else "balancing"
        else:
            self.tilt_deg = round(2.0 * math.sin(t / 3.0) + self.rng.uniform(-0.5, 0.5), 1)
            self.state = "balancing"

        if self.charging:
            self.battery_percent = min(100.0, self.battery_percent + 0.5)
        else:
            self.battery_percent = max(0.0, self.battery_percent - 0.02)

    def hello(self) -> dict:
        return {"type": "hello", "robot_id": self.robot_id, "fw": "mock-1.0", "proto": PROTOCOL_VERSION}

    def telemetry(self) -> dict:
        return {
            "type": "telemetry",
            "seq": self.seq,
            "t_ms": int(self.elapsed() * 1000),
            "battery": {
                "percent": int(round(self.battery_percent)),
                "voltage": round(10.5 + 2.1 * self.battery_percent / 100.0, 2),
                "charging": self.charging,
            },
            "tilt_deg": self.tilt_deg,
            "yaw_deg": self.yaw_deg,
            "state": self.state,
        }

    def t_ms(self) -> int:
        """Robot clock: milliseconds since the robot (simulation) started."""
        return int(self.elapsed() * 1000)


def is_silent(scenario: str, t: float) -> bool:
    """True when the scenario wants telemetry to pause at time t.

    The dropout window is [12, 14) s of every 15 s cycle. At 1 Hz that skips
    the messages at t=12 and t=13, so the app sees a 3 s gap (11 -> 14).
    """
    return scenario == "dropout" and 12.0 <= (t % 15.0) < 14.0


def encode(state: RobotState, scenario: str) -> str:
    """Encode the next telemetry message, corrupting it if the scenario says so."""
    msg = state.telemetry()
    if scenario == "malformed":
        if state.seq % 5 == 0:
            return '{"type": "telemetry", "seq": ' + str(state.seq) + ", BROKEN"
        if state.seq % 7 == 0:
            msg.pop("battery", None)
            msg.pop("tilt_deg", None)
    return json.dumps(msg)


async def handle_incoming(ws: ServerConnection, state: RobotState) -> None:
    """Answer ping with pong (echo t_ms + robot clock); ignore everything else (no motion commands)."""
    async for raw in ws:
        try:
            msg = json.loads(raw)
        except (TypeError, ValueError):
            continue
        if isinstance(msg, dict) and msg.get("type") == "ping":
            try:
                pong = {"type": "pong", "t_ms": msg.get("t_ms"), "robot_t_ms": state.t_ms()}
                await ws.send(json.dumps(pong))
            except websockets.ConnectionClosed:
                return


class MockRobot:
    """One simulated robot shared by every connection to the server.

    Like real hardware, the robot has a single clock: seq, t_ms, battery and
    the scenario timeline keep running when a client disconnects and
    reconnects, so the app can detect lost messages across reconnects.
    The clock starts with the first client connection.
    """

    def __init__(self, scenario: str, period_s: float) -> None:
        self.scenario = scenario
        self.period_s = period_s
        self.state = RobotState(scenario=scenario)
        self.clients: set[ServerConnection] = set()
        self._producer: asyncio.Task | None = None
        self._events: asyncio.Task | None = None
        # Charging state as announced by events. Telemetry follows this flag, so a
        # telemetry message never reports a transition before its event was sent.
        self._announced_charging = False

    def ensure_running(self) -> None:
        if self._producer is None:
            self.state.started_at = time.monotonic()
            self._producer = asyncio.create_task(self._produce())
            self._events = asyncio.create_task(self._emit_events())

    async def _emit_events(self) -> None:
        """Send each charging event at its exact scenario time, independent of the 1 Hz period.

        Events carry the transition time on the robot clock and do not use the
        telemetry seq counter (protocol v0.2).
        """
        for at, name in CHARGE_EVENTS.get(self.scenario, []):
            delay = at - self.state.elapsed()
            if delay > 0:
                await asyncio.sleep(delay)
            self._announced_charging = name == "charging_started"
            if self.clients:
                websockets.broadcast(self.clients, json.dumps({"type": "event", "name": name, "t_ms": int(at * 1000)}))

    async def _produce(self) -> None:
        loop = asyncio.get_running_loop()
        next_at = loop.time()
        while True:
            t = self.state.elapsed()
            self.state.tick(t)
            if self.scenario in CHARGE_EVENTS and self.state.charging != self._announced_charging:
                # The time-based transition is due but its event has not gone out yet
                # (both are scheduled for the same instant): keep the announced state.
                self.state.charging = self._announced_charging
                self.state.state = "charging" if self._announced_charging else "docking"
            if not is_silent(self.scenario, t) and self.clients:
                websockets.broadcast(self.clients, encode(self.state, self.scenario))
            # schedule against an absolute clock so the period does not drift
            next_at += self.period_s
            await asyncio.sleep(max(0.0, next_at - loop.time()))

    async def handler(self, ws: ServerConnection) -> None:
        if ws.request is not None and ws.request.path != PATH:
            await ws.close(code=1008, reason=f"use path {PATH}")
            return
        await ws.send(json.dumps(self.state.hello()))
        self.clients.add(ws)
        self.ensure_running()
        try:
            await handle_incoming(ws, self.state)
        except websockets.ConnectionClosed:
            pass
        finally:
            self.clients.discard(ws)


def make_handler(scenario: str, period_s: float):
    """Return a connection handler backed by one shared MockRobot."""
    return MockRobot(scenario, period_s).handler


async def run(host: str, port: int, scenario: str, period_s: float, ready: asyncio.Event | None = None) -> None:
    async with serve(make_handler(scenario, period_s), host, port) as server:
        if ready is not None:
            ready.set()
        print(f"Mock robot '{scenario}' listening on ws://{host}:{port}{PATH}", flush=True)
        await server.serve_forever()


def main() -> None:
    parser = argparse.ArgumentParser(description="CDTP mock robot (placeholder protocol v0.2)")
    parser.add_argument("--transport", choices=["ble", "ws"], default="ble",
                        help="ble: Bluetooth LE peripheral for the app (default); "
                             "ws: WebSocket, only for the mock's own tests")
    parser.add_argument("--sim", action="store_true",
                        help="BLE: values from the browser robot simulator (tools/robot_sim), "
                             "served on http://localhost:8000")
    parser.add_argument("--na", action="store_true",
                        help="BLE: send battery, tilt and charging as NA, like the robot's firmware today")
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--scenario", choices=sorted(SCENARIOS), default="normal")
    parser.add_argument("--period", type=float, default=1.0, help="telemetry period in seconds (default 1.0 = 1 Hz)")
    parser.add_argument("--list", action="store_true", help="list scenarios and exit")
    args = parser.parse_args()
    if args.list:
        for name, desc in SCENARIOS.items():
            print(f"{name:13s} {desc}")
        return
    try:
        if args.transport == "ble":
            import ble_server

            asyncio.run(ble_server.run_ble(args.scenario, args.period, args.na, args.sim))
        else:
            asyncio.run(run(args.host, args.port, args.scenario, args.period))
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
