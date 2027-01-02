#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Local E11 pan control. One command per observed jog, no automatic retries."""
import argparse
import errno
from pathlib import Path

PAN = Path("/sys/bus/spi/devices/spi3.0")
ERRORS = {
    errno.ERANGE: "direction limit or session budget reached",
    errno.EBUSY: "another operation is in progress",
    errno.EAGAIN: "jog cooldown is active",
    errno.ECANCELED: "stop latched, inspect the device",
    errno.EPERM: "motion disabled or insufficient permissions",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", nargs="?", default="status",
                        choices=("status", "stop", "left", "right"))
    parser.add_argument("--supervised", action="store_true",
                        help="Confirm a clear path and an observer at the device")
    args = parser.parse_args()
    if (PAN / "driver").resolve().name != "e11-pan":
        parser.error("E11 pan driver is not bound")
    try:
        if args.command == "stop":
            # Never wait for a status check or acquire the motion lock here.
            (PAN / "stop").write_text("stop")
        elif args.command != "status":
            if not args.supervised:
                parser.error("a jog requires --supervised")
            status = (PAN / "status").read_text()
            if not status.startswith("idle enabled=1 stopped=0 "):
                parser.error(status.strip())
            (PAN / "check").write_text(args.command + "4")
        print((PAN / "status").read_text().strip())
    except OSError as exc:
        reason = ERRORS.get(exc.errno, str(exc))
        raise SystemExit(f"{args.command}: {reason}. Check position before retrying.") from exc


if __name__ == "__main__":
    main()
