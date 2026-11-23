"""MD-16 tester tests, derived independently from the acceptance criteria and protocol v0.2.

Run: cd tools/mock_robot && python -m pytest -q
"""

import asyncio
import json
import statistics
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


async def drain(ws, duration: float) -> list[tuple[float, dict]]:
    """(monotonic arrival time, parsed message) for everything received within duration."""
    out: list[tuple[float, dict]] = []
    end = time.monotonic() + duration
    while (left := end - time.monotonic()) > 0:
        try:
            raw = await asyncio.wait_for(ws.recv(), left)
        except asyncio.TimeoutError:
            break
        out.append((time.monotonic(), json.loads(raw)))
    return out


def run(coro):
    return asyncio.run(coro)


# ---- K2: event at the moment charging changes, with the right t_ms -----------

def test_charge_cycle_event_and_telemetry_are_consistent_at_1hz():
    """At the real 1 Hz rate, over a full start/stop/start cycle:
    - each event arrives before any telemetry that already shows the new state,
    - every telemetry sample's charging flag matches the event timeline at its t_ms,
    - events do not consume seq numbers,
    - events arrive within 0.15 s of their robot time (not delayed to a tick).
    """
    async def go():
        async with running("charge_cycle", period=1.0) as url:
            async with websockets.connect(url) as ws:
                t0 = time.monotonic()
                msgs = await drain(ws, 18.6)
        return t0, msgs

    t0, msgs = run(go())
    assert msgs[0][1]["type"] == "hello"
    events = [(t - t0, m) for t, m in msgs if m["type"] == "event"]
    assert [(m["name"], m["t_ms"]) for _, m in events] == [
        ("charging_started", 8000), ("charging_stopped", 14000), ("charging_started", 18000)]
    for arrival, ev in events:
        assert abs(arrival - ev["t_ms"] / 1000) <= 0.15, (arrival, ev)

    telem = [m for _, m in msgs if m["type"] == "telemetry"]
    assert [m["seq"] for m in telem] == list(range(1, len(telem) + 1))
    for m in telem:
        assert m["battery"]["charging"] is mr.charging_at("charge_cycle", m["t_ms"] / 1000), m

    # Ordering: a telemetry message showing the new state may precede its event only
    # when both are produced at the same instant (transitions fall exactly on 1 Hz ticks;
    # the order of the two is then a race - see review Ö1).
    charging_seen = False
    last_event_ms = None
    for _, m in msgs[1:]:
        if m["type"] == "event":
            charging_seen = m["name"] == "charging_started"
            last_event_ms = m["t_ms"]
        elif m["type"] == "telemetry" and m["battery"]["charging"] is not charging_seen:
            upcoming = next(e for _, e in msgs if e["type"] == "event" and e["t_ms"] > (last_event_ms or -1))
            assert abs(m["t_ms"] - upcoming["t_ms"]) <= 20, m


def test_event_is_not_tied_to_the_telemetry_tick():
    """With a 0.7 s period the ticks are at 7.7 s and 8.4 s; the event must still be
    sent at 8.0 s, between them, and telemetry after it must report charging."""
    async def go():
        async with running("charging", period=0.7) as url:
            async with websockets.connect(url) as ws:
                t0 = time.monotonic()
                msgs = await drain(ws, 9.0)
        return [(t - t0, m) for t, m in msgs]

    msgs = run(go())
    idx = next(i for i, (_, m) in enumerate(msgs) if m["type"] == "event")
    arrival, ev = msgs[idx]
    assert ev["t_ms"] == 8000 and 7.9 <= arrival <= 8.15
    before = [m for _, m in msgs[1:idx] if m["type"] == "telemetry"]
    after = [m for _, m in msgs[idx + 1:] if m["type"] == "telemetry"]
    assert before[-1]["t_ms"] < 7800 and before[-1]["battery"]["charging"] is False
    assert after[0]["t_ms"] > 8300 and all(m["battery"]["charging"] for m in after)


def test_every_connected_client_gets_the_event():
    async def go():
        async with running("charging", period=1.0) as url:
            async with websockets.connect(url) as a, websockets.connect(url) as b:
                ra, rb = await asyncio.gather(drain(a, 8.5), drain(b, 8.5))
        return ra, rb

    ra, rb = run(go())
    for msgs in (ra, rb):
        assert [m for _, m in msgs if m["type"] == "event"] == [
            {"type": "event", "name": "charging_started", "t_ms": 8000}]


def test_late_joiner_learns_charging_state_from_telemetry():
    """A client that connects after t=8 s does not get a replayed event (like a real
    robot) but its very first telemetry already reports charging, state=charging, and
    t_ms continues the robot clock."""
    async def go():
        async with running("charging", period=1.0) as url:
            async with websockets.connect(url) as first:
                await drain(first, 9.2)
                async with websockets.connect(url) as late:
                    return await drain(late, 1.5)

    msgs = [m for _, m in run(go())]
    assert msgs[0]["type"] == "hello"
    assert not [m for m in msgs if m["type"] == "event"]
    telem = [m for m in msgs if m["type"] == "telemetry"]
    assert telem
    assert telem[0]["battery"]["charging"] is True and telem[0]["state"] == "charging"
    assert telem[0]["t_ms"] >= 9000 and telem[0]["seq"] >= 10


def test_reconnecting_client_misses_event_but_telemetry_shows_transition():
    """Disconnect over the transition: no event is buffered, but after reconnect
    telemetry shows charging=true, so the app's T8 fallback has data."""
    async def go():
        async with running("charging", period=1.0) as url:
            async with websockets.connect(url) as ws:
                before = await drain(ws, 7.3)
            await asyncio.sleep(1.2)  # disconnected over t=8.0
            async with websockets.connect(url) as ws:
                after = await drain(ws, 1.2)
        return before, after

    before, after = run(go())
    t_before = [m for _, m in before if m["type"] == "telemetry"]
    t_after = [m for _, m in after if m["type"] == "telemetry"]
    assert not [m for _, m in before + after if m["type"] == "event"]
    assert t_before[-1]["battery"]["charging"] is False
    assert t_after and t_after[0]["battery"]["charging"] is True
    assert t_after[0]["seq"] > t_before[-1]["seq"] + 1  # seq gap reveals the lost samples


# ---- K1: yaw_deg, turn and drive --------------------------------------------

def test_turn_yaw_is_positive_monotonic_and_follows_profile():
    """turn = left (counter-clockwise) turn: yaw grows 0 -> +90 and is never negative
    beyond noise; each sample matches the 3 s ramp at its t_ms."""
    async def go():
        async with running("turn", period=0.25) as url:
            async with websockets.connect(url) as ws:
                return await drain(ws, 7.0)

    telem = [m for _, m in run(go()) if m["type"] == "telemetry"]
    yaws = [m["yaw_deg"] for m in telem]
    assert min(yaws) >= -0.3
    assert max(yaws) <= 90.3
    for prev, cur in zip(yaws, yaws[1:]):
        assert cur >= prev - 0.7  # non-decreasing within +/-0.3 noise (and rounding)
    for m in telem:
        # yaw is sampled at tick time, t_ms at send time (a few ms later)
        expected = mr.yaw_at("turn", m["t_ms"] / 1000)
        assert abs(m["yaw_deg"] - expected) <= 0.3 + 0.5, m
        t = m["t_ms"] / 1000
        if min(abs(t - 3.0), abs(t - 6.0)) > 0.05:  # skip samples right at a boundary
            assert (m["state"] == "moving") is (3.0 < t < 6.0), m


def test_drive_moves_between_3_and_13_s_with_constant_heading():
    async def go():
        async with running("drive", period=0.5) as url:
            async with websockets.connect(url) as ws:
                return await drain(ws, 14.2)

    telem = [m for _, m in run(go()) if m["type"] == "telemetry"]
    moving = [m["t_ms"] / 1000 for m in telem if m["state"] == "moving"]
    assert moving and 2.99 <= min(moving) <= 3.1 and 12.4 <= max(moving) < 13.05
    assert {m["state"] for m in telem} == {"balancing", "moving"}
    assert all(abs(m["yaw_deg"]) <= 0.3 for m in telem)
    assert telem[-1]["state"] == "balancing"


def test_yaw_deg_is_float_in_every_scenario():
    for scenario in mr.SCENARIOS:
        s = mr.RobotState(scenario=scenario)
        for t in (0.0, 4.0, 9.0, 15.0, 20.0):
            s.tick(t)
            m = s.telemetry()
            if scenario == "malformed":
                continue
            assert isinstance(m["yaw_deg"], float), (scenario, t)


# ---- K3: pong.robot_t_ms and clock sync --------------------------------------

def test_clock_offset_from_several_pings_is_stable_and_matches_event_time():
    """Estimate offset = robot_t - (send + RTT/2) from 10 pings (protocol 'Saat eşlemesi').
    The estimates must agree within 20 ms, and the event's t_ms converted to the local
    clock must match its arrival time within 0.15 s."""
    async def go():
        async with running("charging", period=1.0) as url:
            async with websockets.connect(url) as ws:
                await ws.recv()  # hello
                samples = []
                event_at = None
                event = None
                for i in range(10):
                    sent = time.monotonic()
                    await ws.send(json.dumps({"type": "ping", "t_ms": i}))
                    while True:
                        m = json.loads(await asyncio.wait_for(ws.recv(), 3))
                        if m["type"] == "pong" and m["t_ms"] == i:
                            recv = time.monotonic()
                            break
                    samples.append((m["robot_t_ms"], sent * 1000, (recv - sent) * 1000))
                    await asyncio.sleep(0.3)
                while event is None:
                    m = json.loads(await asyncio.wait_for(ws.recv(), 10))
                    if m["type"] == "event":
                        event_at, event = time.monotonic(), m
        return samples, event_at, event

    samples, event_at, event = run(go())
    robot_ts = [s[0] for s in samples]
    assert robot_ts == sorted(robot_ts) and all(isinstance(r, int) for r in robot_ts)
    offsets = [robot - (sent + rtt / 2) for robot, sent, rtt in samples]
    assert max(offsets) - min(offsets) <= 20
    best = min(samples, key=lambda s: s[2])
    offset = best[0] - (best[1] + best[2] / 2)
    event_local_ms = event["t_ms"] - offset
    assert abs(event_local_ms - event_at * 1000) <= 150
    assert statistics.pstdev(offsets) <= 10


def test_pong_robot_clock_continues_across_reconnect():
    async def pong(ws, tag):
        await ws.send(json.dumps({"type": "ping", "t_ms": tag}))
        while True:
            m = json.loads(await asyncio.wait_for(ws.recv(), 3))
            if m["type"] == "pong":
                return m

    async def go():
        async with running("normal", period=1.0) as url:
            async with websockets.connect(url) as ws:
                await asyncio.sleep(0.5)
                p1 = await pong(ws, 1)
            await asyncio.sleep(0.5)
            async with websockets.connect(url) as ws:
                p2 = await pong(ws, 2)
        return p1, p2

    p1, p2 = run(go())
    assert p1["t_ms"] == 1 and p2["t_ms"] == 2
    assert 400 <= p2["robot_t_ms"] - p1["robot_t_ms"] <= 800  # not reset to ~0 on reconnect


def test_pong_without_t_ms_still_has_robot_clock():
    async def go():
        async with running("normal", period=1.0) as url:
            async with websockets.connect(url) as ws:
                await ws.send(json.dumps({"type": "ping"}))
                while True:
                    m = json.loads(await asyncio.wait_for(ws.recv(), 3))
                    if m["type"] == "pong":
                        return m

    m = run(go())
    assert m["t_ms"] is None and isinstance(m["robot_t_ms"], int)


@pytest.mark.parametrize("scenario", ["normal", "turn", "drive", "fall", "dropout"])
def test_no_events_outside_charging_scenarios(scenario):
    assert mr.CHARGE_EVENTS.get(scenario, []) == []
    s = mr.RobotState(scenario=scenario)
    for t in range(0, 20):
        s.tick(float(t))
        assert s.charging is False
