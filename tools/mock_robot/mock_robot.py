"""Mock robot WebSocket server for the CDTP mobile app.

Implements docs/protocol.md v0.1 so the app can be developed and tested
without robot hardware.

Usage:
    python mock_robot.py                      # normal scenario on 0.0.0.0:8765
    python mock_robot.py --scenario dropout   # see --help for all scenarios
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

PROTOCOL_VERSION = "0.1"
PATH = "/telemetry"

SCENARIOS = {
    "normal": "Steady 1 Hz telemetry, robot balancing, small tilt noise.",
    "dropout": "Normal, but telemetry stops for 3 s every 15 s (tests the 2 s disconnect rule).",
    "malformed": "Every 5th message is invalid JSON; every 7th is valid JSON missing fields.",
    "charging": "Robot is idle, then 'docks' and reports charging=true from t=8 s on.",
    "fall": "Tilt grows from 0 to 60 degrees over 10 s, then state becomes 'fallen'.",
}


@dataclass
class RobotState:
    """Simulated robot state; advanced by tick() once per telemetry period."""

    scenario: str = "normal"
    robot_id: str = "mock-robot"
    battery_percent: float = 82.0
    charging: bool = False
    tilt_deg: float = 0.0
    state: str = "balancing"
    seq: int = 0
    started_at: float = field(default_factory=time.monotonic)
    rng: random.Random = field(default_factory=lambda: random.Random(42))

    def elapsed(self) -> float:
        return time.monotonic() - self.started_at

    def tick(self, t: float) -> None:
        """Advance the simulation to scenario time t (seconds)."""
        self.seq += 1
        if self.scenario == "charging":
            self.state = "idle" if t < 6 else ("docking" if t < 8 else "charging")
            self.charging = t >= 8
            self.tilt_deg = 0.0 if self.charging else round(self.rng.uniform(-1.5, 1.5), 1)
        elif self.scenario == "fall":
            self.tilt_deg = round(min(60.0, t * 6.0), 1)
            self.state = "fallen" if t >= 10 else "balancing"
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
            "state": self.state,
        }


def is_silent(scenario: str, t: float) -> bool:
    """True when the scenario wants telemetry to pause at time t."""
    return scenario == "dropout" and (t % 15.0) >= 12.0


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


async def handle_incoming(ws: ServerConnection) -> None:
    """Answer ping messages with pong; ignore everything else (no motion commands)."""
    async for raw in ws:
        try:
            msg = json.loads(raw)
        except (TypeError, ValueError):
            continue
        if isinstance(msg, dict) and msg.get("type") == "ping":
            await ws.send(json.dumps({"type": "pong", "t_ms": msg.get("t_ms")}))


def make_handler(scenario: str, period_s: float):
    async def handler(ws: ServerConnection) -> None:
        if ws.request is not None and ws.request.path != PATH:
            await ws.close(code=1008, reason=f"use path {PATH}")
            return
        state = RobotState(scenario=scenario)
        await ws.send(json.dumps(state.hello()))
        reader = asyncio.create_task(handle_incoming(ws))
        try:
            while True:
                t = state.elapsed()
                state.tick(t)
                if not is_silent(scenario, t):
                    await ws.send(encode(state, scenario))
                await asyncio.sleep(period_s)
        except websockets.ConnectionClosed:
            pass
        finally:
            reader.cancel()

    return handler


async def run(host: str, port: int, scenario: str, period_s: float, ready: asyncio.Event | None = None) -> None:
    async with serve(make_handler(scenario, period_s), host, port) as server:
        if ready is not None:
            ready.set()
        print(f"Mock robot '{scenario}' listening on ws://{host}:{port}{PATH}", flush=True)
        await server.serve_forever()


def main() -> None:
    parser = argparse.ArgumentParser(description="CDTP mock robot (protocol v0.1)")
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--scenario", choices=sorted(SCENARIOS), default="normal")
    parser.add_argument("--period", type=float, default=1.0, help="telemetry period in seconds (default 1.0 = 1 Hz)")
    parser.add_argument("--list", action="store_true", help="list scenarios and exit")
    args = parser.parse_args()
    if args.list:
        for name, desc in SCENARIOS.items():
            print(f"{name:10s} {desc}")
        return
    try:
        asyncio.run(run(args.host, args.port, args.scenario, args.period))
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
