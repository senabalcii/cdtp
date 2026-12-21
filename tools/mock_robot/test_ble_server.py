"""BLE mock of the robot's ESP32 (ADR-016), without a Bluetooth radio: the
GATT server is replaced by a stand-in that records notifications."""

import asyncio

import ble_server as bs


class FakeChar:
    def __init__(self):
        self.value = bytearray()


class FakeServer:
    def __init__(self):
        self.chars = {u: FakeChar() for u in bs.VALUES}
        self.sent: list[tuple[str, str]] = []

    def get_characteristic(self, uuid):
        return self.chars[uuid]

    def update_value(self, service, uuid):
        assert service == bs.SERVICE_UUID
        self.sent.append((uuid, bytes(self.chars[uuid].value).decode("utf-8")))
        return True


def run_for(robot: bs.BleMockRobot, seconds: float, start_at: float = 0.0):
    async def go():
        robot.state.started_at -= start_at
        task = asyncio.create_task(robot.run())
        await asyncio.sleep(seconds)
        task.cancel()
    asyncio.run(go())


def test_layout_matches_the_robot_team():
    assert bs.SERVICE_UUID == "3c4a0001-8e6c-4a9f-9c48-7e83b16f4d20"
    assert bs.UPTIME_MS == "3c4a0008-8e6c-4a9f-9c48-7e83b16f4d20"
    assert len(bs.VALUES) == 8


def test_every_value_about_once_a_second_uptime_last():
    server = FakeServer()
    robot = bs.BleMockRobot(server, "normal", period_s=0.2)
    run_for(robot, 0.75)
    ticks = [v for u, v in server.sent if u == bs.UPTIME_MS]
    assert 3 <= len(ticks) <= 5
    assert [int(v) for v in ticks] == sorted(int(v) for v in ticks)
    first_round = [u for u, _ in server.sent[:8]]
    assert first_round == bs.VALUES  # uptime (the tick) comes last
    assert server.chars[bs.COMMAND].value == b"STOP"
    assert server.chars[bs.GLOVE_LINK].value == b"LINK_OK"
    float(server.chars[bs.TILT].value.decode())
    float(server.chars[bs.BATTERY_V].value.decode())


def test_na_mode_sends_na_like_the_firmware_today():
    server = FakeServer()
    robot = bs.BleMockRobot(server, "normal", period_s=0.2, na=True)
    run_for(robot, 0.3)
    for u in (bs.BATTERY_V, bs.TILT, bs.CHARGING):
        assert server.chars[u].value == b"NA"


def test_command_change_goes_out_at_once():
    server = FakeServer()
    robot = bs.BleMockRobot(server, "drive", period_s=10.0)
    # 2,95 s into the scenario: FORWARD starts at 3 s, the next round is 10 s away.
    run_for(robot, 0.4, start_at=2.95)
    commands = [v for u, v in server.sent if u == bs.COMMAND]
    assert commands[0] == "STOP" and commands[-1] == "FORWARD"


def test_charging_start_goes_out_at_once():
    server = FakeServer()
    robot = bs.BleMockRobot(server, "charging", period_s=10.0)
    run_for(robot, 0.4, start_at=7.9)
    charging = [v for u, v in server.sent if u == bs.CHARGING]
    assert charging[0] == "0" and charging[-1] == "1"


def test_restart_resets_the_uptime():
    server = FakeServer()
    robot = bs.BleMockRobot(server, "normal", period_s=0.1)
    run_for(robot, 0.3, start_at=50)
    robot.restart()
    run_for(robot, 0.15)
    assert int(server.chars[bs.UPTIME_MS].value.decode()) < 5000


def test_sim_mode_takes_command_tilt_and_charging_from_the_browser():
    server = FakeServer()
    sim = bs.SimState()
    robot = bs.BleMockRobot(server, "normal", period_s=0.2, sim=sim)
    sim.update({"command": "RIGHT", "glove_link": "LINK_LOST", "tilt": 12.34, "charging": True})
    run_for(robot, 0.3)
    assert server.chars[bs.COMMAND].value == b"RIGHT"
    assert server.chars[bs.GLOVE_LINK].value == b"LINK_LOST"
    assert server.chars[bs.TILT].value == b"12.3"
    assert server.chars[bs.CHARGING].value == b"1"
    assert server.chars[bs.PACKET_AGE_MS].value == b"NA"


def test_sim_change_goes_out_between_rounds():
    async def go():
        server = FakeServer()
        sim = bs.SimState()
        robot = bs.BleMockRobot(server, "normal", period_s=10.0, sim=sim)
        task = asyncio.create_task(robot.run())
        await asyncio.sleep(0.15)
        sim.update({"command": "FORWARD"})
        await asyncio.sleep(0.2)
        task.cancel()
        return [v for u, v in server.sent if u == bs.COMMAND]

    assert asyncio.run(go())[-1] == "FORWARD"


def test_sim_servers_serve_the_page_and_take_the_state():
    import json
    import socket
    import urllib.request

    import websockets

    def free_port():
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0))
            return s.getsockname()[1]

    async def go():
        sim = bs.SimState()
        hp, wp = free_port(), free_port()
        httpd, ws_serve = bs.start_sim_servers(sim, hp, wp)
        server = await ws_serve
        try:
            page = await asyncio.to_thread(
                lambda: urllib.request.urlopen(f"http://127.0.0.1:{hp}/").read().decode())
            async with websockets.connect(f"ws://127.0.0.1:{wp}") as ws:
                await ws.send(json.dumps({"command": "LEFT", "tilt": 3.5, "charging": False}))
                await asyncio.sleep(0.1)
        finally:
            server.close()
            httpd.shutdown()
        return page, sim

    page, sim = asyncio.run(go())
    assert "CDTP Robot Simülatörü" in page
    assert sim.command == "LEFT" and sim.tilt == 3.5
