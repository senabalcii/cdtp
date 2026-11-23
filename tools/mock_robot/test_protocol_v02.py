"""MD-16: protocol v0.2 features of the mock robot (yaw, instant charging events, clock sync).

Run: cd tools/mock_robot && python -m pytest -q
"""

import asyncio
import json
import time
from contextlib import asynccontextmanager

import pytest
import websockets
from websockets.asyncio.server import serve

import mock_robot as mr


@asynccontextmanager
async def running(scenario: str, period: float = 1.0):
    async with serve(mr.make_handler(scenario, period), "127.0.0.1", 0) as server:
        port = server.sockets[0].getsockname()[1]
        yield f"ws://127.0.0.1:{port}{mr.PATH}"


async def record(url: str, duration: float) -> list[tuple[float, dict]]:
    """(arrival time since connect, parsed message) for everything received within duration."""
    out: list[tuple[float, dict]] = []
    async with websockets.connect(url) as ws:
        t0 = time.monotonic()
        while (left := duration - (time.monotonic() - t0)) > 0:
            try:
                raw = await asyncio.wait_for(ws.recv(), left)
            except asyncio.TimeoutError:
                break
            out.append((time.monotonic() - t0, json.loads(raw)))
    return out


def run(coro):
    return asyncio.run(coro)


# ---- pure timeline functions -------------------------------------------------

def test_charging_timeline_charging_scenario():
    assert mr.charging_at("charging", 7.999) is False
    assert mr.charging_at("charging", 8.0) is True
    assert mr.charging_at("charging", 100.0) is True
    assert mr.charging_at("normal", 100.0) is False


def test_charging_timeline_charge_cycle():
    expected = {7.9: False, 8.0: True, 13.9: True, 14.0: False, 17.9: False, 18.0: True}
    for t, charging in expected.items():
        assert mr.charging_at("charge_cycle", t) is charging, t


def test_yaw_turn_profile():
    assert mr.yaw_at("turn", 0.0) == 0.0
    assert mr.yaw_at("turn", 3.0) == 0.0
    assert mr.yaw_at("turn", 4.5) == pytest.approx(45.0)
    assert mr.yaw_at("turn", 6.0) == 90.0
    assert mr.yaw_at("turn", 60.0) == 90.0
    assert mr.yaw_at("normal", 4.5) == 0.0


def test_drive_scenario_states():
    s = mr.RobotState(scenario="drive")
    s.tick(1.0)
    assert s.state == "balancing"
    s.tick(5.0)
    assert s.state == "moving" and abs(s.yaw_deg) <= 0.3
    s.tick(13.0)
    assert s.state == "balancing"


def test_telemetry_charging_flag_follows_timeline():
    s = mr.RobotState(scenario="charge_cycle")
    for t, charging, state in [(2, False, "idle"), (7, False, "docking"), (9, True, "charging"),
                               (15, False, "docking"), (19, True, "charging")]:
        s.tick(float(t))
        m = s.telemetry()
        assert m["battery"]["charging"] is charging and m["state"] == state, t


# ---- over a real socket --------------------------------------------------------

def test_charging_event_is_instant_and_carries_exact_robot_time():
    """The event arrives at t≈8.0 s, not at the next 1 Hz tick, and t_ms == 8000."""
    async def go():
        async with running("charging", period=1.0) as url:
            return await record(url, 9.6)

    msgs = run(go())
    events = [(t, m) for t, m in msgs if m["type"] == "event"]
    assert len(events) == 1
    t_arrival, ev = events[0]
    assert ev == {"type": "event", "name": "charging_started", "t_ms": 8000}
    # instant: within 0.25 s of the transition on the client side (connect ≈ robot start)
    assert 7.8 <= t_arrival <= 8.25
    # events do not consume telemetry seq numbers
    seqs = [m["seq"] for _, m in msgs if m["type"] == "telemetry"]
    assert seqs == list(range(1, len(seqs) + 1))
    # telemetry after the event reports charging
    after = [m for t, m in msgs if m["type"] == "telemetry" and t > t_arrival + 0.05]
    assert after and all(m["battery"]["charging"] for m in after)


def test_charge_cycle_emits_start_stop_start_in_order():
    async def go():
        async with running("charge_cycle", period=1.0) as url:
            return await record(url, 18.6)

    events = [m for _, m in run(go()) if m["type"] == "event"]
    assert [(e["name"], e["t_ms"]) for e in events] == [
        ("charging_started", 8000), ("charging_stopped", 14000), ("charging_started", 18000)]


def test_turn_yaw_over_socket_goes_from_0_to_90():
    async def go():
        async with running("turn", period=0.25) as url:
            return await record(url, 7.0)

    telem = [m for _, m in run(go()) if m["type"] == "telemetry"]
    first, last = telem[0], telem[-1]
    assert abs(first["yaw_deg"]) <= 0.3
    assert 89.7 <= last["yaw_deg"] <= 90.3
    assert any(m["state"] == "moving" for m in telem)


def test_pong_robot_clock_matches_telemetry_clock():
    """Clock sync: pong.robot_t_ms is on the same clock as telemetry t_ms."""
    async def go():
        async with running("normal", period=0.2) as url:
            async with websockets.connect(url) as ws:
                await ws.recv()  # hello
                await asyncio.sleep(1.0)
                last_telem = None
                await ws.send(json.dumps({"type": "ping", "t_ms": 1}))
                while True:
                    m = json.loads(await asyncio.wait_for(ws.recv(), 3))
                    if m["type"] == "telemetry":
                        last_telem = m
                    if m["type"] == "pong":
                        return last_telem, m

    telem, pong = run(go())
    assert telem is not None
    assert 0 <= pong["robot_t_ms"] - telem["t_ms"] <= 400


def test_no_events_in_scenarios_without_charging():
    async def go():
        async with running("normal", period=0.1) as url:
            return await record(url, 1.0)

    assert not [m for _, m in run(go()) if m["type"] == "event"]
