#!/usr/bin/env python3
"""Lab bridge over SSH stdio. One exclusive serial owner, no TCP listener."""
import json
import secrets
import sys
import time
from pathlib import Path


def request(port, guard, action, expected):
    token = secrets.token_hex(8)
    actions = {"status": ":", "l": "echo cal-left4 > check",
               "r": "echo cal-right4 > check", "L": "echo mark-left > check",
               "R": "echo mark-right > check", "stop": "echo stop > stop"}
    operation = actions[action]
    if action not in ("status", "stop"):
        if not expected:
            raise RuntimeError("Read status first")
        operation = f'test "$(cat calibration_state)" = "{expected}" && {operation}'
    line = (f"({guard} && cd /sys/bus/spi/devices/spi3.0 && "
            f"test -f calibration_state && {operation} && "
            f"v=$(cat calibration_state) && echo OK{token} \"$v\" || echo FAIL{token})\r")
    if len(line.encode()) >= 4000:
        raise RuntimeError("Guard too long")
    port.write(line.encode())
    deadline = time.monotonic() + 6
    while time.monotonic() < deadline:
        reply = port.readline().decode(errors="replace").strip()
        if reply.startswith("FAIL" + token):
            raise RuntimeError("Device guard, state or command rejected")
        if reply.startswith("OK" + token + " "):
            raw = reply.split(" ", 1)[1]
            values = {k: int(v) for k, v in (part.split("=") for part in raw.split())}
            keys = ["offset", "left", "right", "low", "high", "remaining", "stopped"]
            canonical = " ".join(f"{key}={values[key]}" for key in keys)
            if raw != canonical:
                raise RuntimeError("Bad state")
            return canonical, values
    raise TimeoutError("No acknowledgement. Inspect position before continuing.")


def main():
    import serial
    guard = Path(__file__).with_name("board.guard").read_text().strip()
    if not guard:
        raise RuntimeError("Missing device identity check")
    with serial.Serial("/dev/ttyUSB0", 1500000, timeout=.25, exclusive=True) as port:
        expected = None
        for line in sys.stdin:
            expected, values = request(port, guard, line.strip(), expected)
            print(json.dumps(values), flush=True)


if __name__ == "__main__":
    main()
