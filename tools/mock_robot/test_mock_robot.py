"""Tests for the mock robot. Run: python -m pytest tools/mock_robot -q"""

import asyncio
from contextlib import asynccontextmanager
import json
import time

import pytest
import websockets

from websockets.asyncio.server import serve

import mock_robot as mr


@asynccontextmanager
async def running(scenario: str, period: float = 0.05):
    """Run the mock server on a free port for the duration of the block; yields its URL."""
    async with serve(mr.make_handler(scenario, period), "127.0.0.1", 0) as server:
        port = server.sockets[0].getsockname()[1]
        yield f"ws://127.0.0.1:{port}{mr.PATH}"


async def collect(url: str, n: int, timeout: float = 5.0) -> list[str]:
    out: list[str] = []
    async with websockets.connect(url) as ws:
        while len(out) < n:
            out.append(await asyncio.wait_for(ws.recv(), timeout))
    return out


def run(coro):
    return asyncio.run(coro)


def test_hello_then_telemetry_matches_protocol():
    async def go():
        async with running("normal") as url:
            msgs = [json.loads(m) for m in await collect(url, 4)]
        hello, *telem = msgs
        assert hello == {"type": "hello", "robot_id": "mock-robot", "fw": "mock-1.0", "proto": "0.2"}
        for m in telem:
            assert m["type"] == "telemetry"
            assert set(m) == {"type", "seq", "t_ms", "battery", "tilt_deg", "yaw_deg", "state"}
            assert isinstance(m["yaw_deg"], float)
            assert set(m["battery"]) == {"percent", "voltage", "charging"}
            assert 0 <= m["battery"]["percent"] <= 100
            assert isinstance(m["tilt_deg"], float)
            assert m["state"] in {"idle", "balancing", "moving", "docking", "charging", "fallen"}
        assert [m["seq"] for m in telem] == [1, 2, 3]

    run(go())


def test_default_rate_is_one_hz():
    async def go():
        async with running("normal", period=1.0) as url:
            async with websockets.connect(url) as ws:
                await ws.recv()  # hello
                await ws.recv()  # first telemetry
                t0 = time.monotonic()
                await ws.recv()
                await ws.recv()
                dt = (time.monotonic() - t0) / 2
        assert 0.9 <= dt <= 1.1

    run(go())


def test_ping_gets_pong_with_same_timestamp():
    async def go():
        async with running("normal") as url:
            async with websockets.connect(url) as ws:
                await ws.send(json.dumps({"type": "ping", "t_ms": 123456}))
                for _ in range(20):
                    msg = json.loads(await asyncio.wait_for(ws.recv(), 5))
                    if msg["type"] == "pong":
                        return msg
        return None

    pong = run(go())
    assert set(pong) == {"type", "t_ms", "robot_t_ms"}
    assert pong["type"] == "pong" and pong["t_ms"] == 123456
    assert isinstance(pong["robot_t_ms"], int) and pong["robot_t_ms"] >= 0


def test_wrong_path_is_rejected():
    async def go():
        async with running("normal") as url:
            async with websockets.connect(url.replace(mr.PATH, "/other")) as ws:
                with pytest.raises(websockets.ConnectionClosed):
                    await asyncio.wait_for(ws.recv(), 5)

    run(go())


def test_charging_scenario_switches_charging_flag():
    s = mr.RobotState(scenario="charging")
    s.tick(2.0)
    assert s.charging is False and s.state == "idle"
    s.tick(7.0)
    assert s.state == "docking"
    s.tick(8.0)
    assert s.charging is True and s.state == "charging"
    assert s.telemetry()["battery"]["charging"] is True


def test_fall_scenario_reaches_fallen():
    s = mr.RobotState(scenario="fall")
    s.tick(5.0)
    assert s.tilt_deg == 30.0 and s.state == "balancing"
    s.tick(10.0)
    assert s.tilt_deg == 60.0 and s.state == "fallen"


def test_dropout_skips_two_messages_per_cycle_for_a_three_second_gap():
    sent = [t for t in range(0, 30) if not mr.is_silent("dropout", float(t))]
    gaps = [b - a for a, b in zip(sent, sent[1:])]
    assert max(gaps) == 3
    assert gaps.count(3) == 2  # once per 15 s cycle
    assert not mr.is_silent("normal", 13.0)


def test_malformed_scenario_emits_bad_and_partial_messages():
    s = mr.RobotState(scenario="malformed")
    outputs = []
    for _ in range(14):
        s.tick(0.0)
        outputs.append(mr.encode(s, "malformed"))
    with pytest.raises(json.JSONDecodeError):
        json.loads(outputs[4])  # seq 5
    partial = json.loads(outputs[6])  # seq 7
    assert "battery" not in partial and "tilt_deg" not in partial
    assert json.loads(outputs[0])["seq"] == 1


def test_robot_clock_and_seq_continue_across_reconnects():
    async def go():
        async with running("normal", period=0.05) as url:
            first = [json.loads(m) for m in await collect(url, 3)]
            await asyncio.sleep(0.3)
            second = [json.loads(m) for m in await collect(url, 3)]
        return first, second

    first, second = run(go())
    assert second[0]["type"] == "hello"
    assert second[1]["seq"] > first[-1]["seq"] + 1
    assert second[1]["t_ms"] > first[-1]["t_ms"]
