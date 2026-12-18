"""Tester's acceptance tests for MD-2, derived from the backlog criteria.

These run against real sockets (and a real subprocess for the CLI) rather than
calling RobotState directly. Some take 10-17 s because scenario timing is
wall-clock based. Run: cd tools/mock_robot && python -m pytest -q
"""

import asyncio
from contextlib import asynccontextmanager
import json
import socket
import subprocess
import sys
import time
from pathlib import Path

import websockets
from websockets.asyncio.server import serve

import mock_robot as mr

HERE = Path(__file__).resolve().parent


@asynccontextmanager
async def running(scenario: str, period: float):
    async with serve(mr.make_handler(scenario, period), "127.0.0.1", 0) as server:
        port = server.sockets[0].getsockname()[1]
        yield f"ws://127.0.0.1:{port}{mr.PATH}"


async def record(url: str, duration: float) -> list[tuple[float, str]]:
    """Collect (arrival time, raw text) for every message received within duration seconds."""
    out: list[tuple[float, str]] = []
    async with websockets.connect(url) as ws:
        t0 = time.monotonic()
        while (left := duration - (time.monotonic() - t0)) > 0:
            try:
                raw = await asyncio.wait_for(ws.recv(), left)
            except asyncio.TimeoutError:
                break
            out.append((time.monotonic() - t0, raw))
    return out


def free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


# Criterion 2: dropout scenario produces a gap longer than the 2 s disconnect rule.
def test_dropout_over_socket_has_gap_over_two_seconds_at_1hz():
    async def go():
        async with running("dropout", period=1.0) as url:
            return await record(url, 17.0)

    msgs = run(go())
    telem = [(t, json.loads(raw)) for t, raw in msgs if json.loads(raw)["type"] == "telemetry"]
    gaps = [(b[0] - a[0], a[1]["seq"], b[1]["seq"]) for a, b in zip(telem, telem[1:])]
    longest, seq_before, seq_after = max(gaps)
    print(f"longest telemetry gap at 1 Hz: {longest:.2f} s, seq {seq_before} -> {seq_after}")
    assert longest > 2.0
    assert 2.5 < longest < 3.5  # criterion: a 3 s outage
    # seq keeps counting during the silence so the app can count lost messages
    assert seq_after - seq_before > 1
    # all other gaps are ~1 s
    assert sorted(g for g, *_ in gaps)[-2] < 1.2


# Criterion 2: malformed scenario over a real socket; connection survives bad frames.
def test_malformed_over_socket_sends_bad_and_partial_and_keeps_going():
    async def go():
        async with running("malformed", period=0.02) as url:
            return await record(url, 0.8)

    raws = [raw for _, raw in run(go())][1:]  # drop hello
    assert len(raws) >= 15
    bad, partial, good = 0, 0, 0
    for raw in raws:
        try:
            m = json.loads(raw)
        except json.JSONDecodeError:
            bad += 1
            continue
        if "battery" not in m:
            partial += 1
        else:
            good += 1
    assert bad >= 3 and partial >= 1 and good >= 8


# Criterion 2: charging scenario over socket: idle -> docking -> charging, flag flips.
def test_charging_over_socket():
    async def go():
        async with running("charging", period=0.5) as url:
            return await record(url, 9.5)

    telem = [m for m in (json.loads(r) for _, r in run(go())) if m["type"] == "telemetry"]
    states = [m["state"] for m in telem]
    assert states[0] == "idle" and "docking" in states and states[-1] == "charging"
    first_charging = next(i for i, m in enumerate(telem) if m["battery"]["charging"])
    assert all(m["battery"]["charging"] for m in telem[first_charging:])
    assert all(m["state"] == "charging" for m in telem[first_charging:])


# Criterion 2: fall scenario over socket: tilt rises monotonically, ends fallen at 60 deg.
def test_fall_over_socket():
    async def go():
        async with running("fall", period=0.5) as url:
            return await record(url, 11.0)

    telem = [json.loads(r) for _, r in run(go())][1:]
    tilts = [m["tilt_deg"] for m in telem]
    assert tilts == sorted(tilts)
    assert telem[-1]["state"] == "fallen" and telem[-1]["tilt_deg"] == 60.0
    assert all(m["state"] == "balancing" for m in telem if m["tilt_deg"] < 59.0)


# Robustness: garbage from the client must not kill the connection or the server.
def test_server_survives_client_garbage():
    async def go():
        async with running("normal", period=0.05) as url:
            async with websockets.connect(url) as ws:
                for junk in [b"\xff\x00\xfe", "not json", "[1,2,3]", "null", '{"type":"ping"}',
                             '{"type":"move","v":1}', "{" * 10000]:
                    await ws.send(junk)
                await ws.send(json.dumps({"type": "ping", "t_ms": 42}))
                pongs, telem = [], 0
                deadline = time.monotonic() + 3
                while time.monotonic() < deadline and not (any(p.get("t_ms") == 42 for p in pongs) and telem >= 3):
                    m = json.loads(await asyncio.wait_for(ws.recv(), 3))
                    if m["type"] == "pong":
                        pongs.append(m)
                    elif m["type"] == "telemetry":
                        telem += 1
            # a fresh client still gets hello afterwards
            async with websockets.connect(url) as ws2:
                hello = json.loads(await asyncio.wait_for(ws2.recv(), 3))
        return pongs, telem, hello

    pongs, telem, hello = run(go())
    assert any(p.get("t_ms") == 42 and isinstance(p.get("robot_t_ms"), int) for p in pongs)
    assert telem >= 3
    assert hello["type"] == "hello"


# Criterion 1/3: several clients (e.g. phone + laptop) are served independently.
def test_two_clients_are_served_independently():
    async def go():
        async with running("normal", period=0.05) as url:
            async with websockets.connect(url) as a, websockets.connect(url) as b:
                ra = [json.loads(await a.recv()) for _ in range(2)]
                rb = [json.loads(await b.recv()) for _ in range(2)]
        return ra, rb

    ra, rb = run(go())
    for r in (ra, rb):
        assert r[0]["type"] == "hello" and r[1]["type"] == "telemetry"


# Criterion 3: one command starts the server bound to all interfaces; a client connects.
def test_cli_single_command_listens_on_all_interfaces():
    port = free_port()
    proc = subprocess.Popen(
        [sys.executable, str(HERE / "mock_robot.py"), "--transport", "ws", "--port", str(port),
         "--scenario", "normal"],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    )
    try:
        banner = proc.stdout.readline()
        assert f"ws://0.0.0.0:{port}/telemetry" in banner

        # connect via a non-loopback address if the machine has one (simulates the phone)
        try:
            host = socket.gethostbyname(socket.gethostname())
        except OSError:
            host = "127.0.0.1"

        async def go():
            async with websockets.connect(f"ws://{host}:{port}/telemetry") as ws:
                return [json.loads(await asyncio.wait_for(ws.recv(), 3)) for _ in range(2)]

        hello, telem = run(go())
        assert hello["type"] == "hello" and telem["type"] == "telemetry"
    finally:
        proc.terminate()
        proc.wait(timeout=5)


def test_cli_rejects_unknown_scenario_and_lists_all():
    bad = subprocess.run([sys.executable, str(HERE / "mock_robot.py"), "--scenario", "nope"],
                         capture_output=True, text=True, timeout=10)
    assert bad.returncode == 2
    listed = subprocess.run([sys.executable, str(HERE / "mock_robot.py"), "--list"],
                            capture_output=True, text=True, timeout=10)
    names = {line.split()[0] for line in listed.stdout.splitlines() if line.strip()}
    assert names == {"normal", "dropout", "malformed", "charging", "charge_cycle", "fall", "turn", "drive"}


def run(coro):
    return asyncio.run(coro)
