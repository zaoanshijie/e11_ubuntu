#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""E11 lab only. Verify zero travel and stop on a fresh, zero-limit module."""
import errno
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

PAN = Path("/sys/bus/spi/devices/spi3.0")
PARAM = Path("/sys/module/e11_pan/parameters")


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def rejected(command, expected):
    try:
        (PAN / "check").write_text(command)
    except OSError as exc:
        require(exc.errno == expected, f"{command}: unexpected error {exc}")
        return
    raise SystemExit(f"{command}: unexpectedly accepted, inspect device")


def main():
    require((PAN / "driver").resolve().name == "e11-pan", "wrong driver")
    for name in ("left_limit", "right_limit"):
        require((PARAM / name).read_text().strip() == "0", "requires zero limits")
    enabled = (PARAM / "allow_jog").read_text().strip() == "Y"
    initial = f"idle enabled={int(enabled)} stopped=0 offset=0 left=0 right=0 remaining=5"
    status = PAN / "status"
    require(status.read_text().strip() == initial, "requires fresh module")
    messages = PAN / "statistics/messages"
    before = messages.read_text()
    try:
        for command in ("left4", "right4"):
            rejected(command, errno.ERANGE if enabled else errno.EPERM)
        with ThreadPoolExecutor(max_workers=1) as pool:
            pending = pool.submit(rejected, "read", errno.ECANCELED)
            deadline = time.monotonic() + 1
            while not status.read_text().startswith("busy "):
                require(not pending.done() and time.monotonic() < deadline, "missed read")
                time.sleep(.001)
            rejected("read", errno.EBUSY)
            (PAN / "stop").write_text("stop")
            pending.result(timeout=2)
        rejected("read", errno.ECANCELED)
        require(status.read_text().strip() == initial.replace("stopped=0", "stopped=1"),
                "stop did not latch")
        require(messages.read_text() == before, "unexpected SPI traffic")
        print("PASS: zero travel, busy, latched stop, no SPI transfers")
    finally:
        (PAN / "stop").write_text("stop")


if __name__ == "__main__":
    main()
