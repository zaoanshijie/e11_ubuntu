#!/usr/bin/env python3
"""Lab bridge over SSH stdio. One exclusive serial owner, no TCP listener."""
import json
import secrets
import sys
import time
from pathlib import Path


def request(port, guard, action, expected, *, upgrade=None):
    token = secrets.token_hex(8)
    actions = {"status": ":", "l": "echo cal-left4 > check",
               "r": "echo cal-right4 > check", "L": "echo mark-left > check",
               "R": "echo mark-right > check", "stop": "echo stop > stop"}
    operation = actions[action] if upgrade is None else upgrade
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
    deadline = time.monotonic() + (20 if upgrade else 6)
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


def resume(port, guard, expected, *, clear=False):
    """User-confirmed migration only. Refuse any mismatch, never issue motion."""
    import hashlib
    from http.server import BaseHTTPRequestHandler, HTTPServer
    import ipaddress
    import threading
    if not expected:
        raise RuntimeError("Read status first")
    state = dict(part.split("=") for part in expected.split())
    low = int(state["low"])
    if state["stopped"] != "0":
        raise RuntimeError("Cannot clear a latched stop")
    if not clear and (state["left"] != "1" or state["right"] != "1"
            or not -64 <= low < 0 or int(state["offset"]) != low + 64
            or int(state["high"]) != low + 64):
        raise RuntimeError("Only an unchanged position at the former right cap can resume")
    folder = Path(__file__).parent
    ip = str(ipaddress.IPv4Address((folder / "lab.ip").read_text().strip()))
    payload = (folder / "pan11.ko").read_bytes()
    digest = hashlib.sha256(payload).hexdigest()
    path = "/" + secrets.token_hex(16)

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def do_GET(self):
            if self.path != path:
                self.send_error(404)
                return
            self.send_response(200)
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)

    with HTTPServer((ip, 0), Handler) as server:
        url = f"http://{ip}:{server.server_port}{path}"
        precheck = ":" if clear else "test ! -e /sys/module/e11_pan/parameters/resume_left"
        params = "" if clear else f" resume_left={low}"
        op = (f"{precheck} && "
              f"d=$(mktemp -d /run/pan11.XXXXXX) && cd \"$d\" && "
              f"curl -fsS --max-time 8 {url} -o pan11.ko && "
              f"echo '{digest}  pan11.ko' | sha256sum -c - && "
              f"test \"$(cat /sys/bus/spi/devices/spi3.0/calibration_state)\" = \"{expected}\" && "
              f"rmmod e11_pan && insmod ./pan11.ko allow_jog=1 calibration=1{params} && "
              f"cd /sys/bus/spi/devices/spi3.0")
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            return request(port, guard, "clear" if clear else "resume", expected, upgrade=op)
        finally:
            server.shutdown()


def main():
    import serial
    guard = Path(__file__).with_name("board.guard").read_text().strip()
    if not guard:
        raise RuntimeError("Missing device identity check")
    with serial.Serial("/dev/ttyUSB0", 1500000, timeout=.25, exclusive=True) as port:
        expected = None
        for line in sys.stdin:
            if line.strip() in ("resume", "clear"):
                expected, values = resume(port, guard, expected, clear=line.strip() == "clear")
            else:
                expected, values = request(port, guard, line.strip(), expected)
            print(json.dumps(values), flush=True)


if __name__ == "__main__":
    main()
