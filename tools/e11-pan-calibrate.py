#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""E11 水平云台人工标定。默认模拟，实机须在板上交互终端运行。"""
import argparse
import json
import math
from pathlib import Path
import sys
import time

PAN = Path("/sys/bus/spi/devices/spi3.0")
PROFILE = Path("/var/lib/e11-pan/span.json")
HELP = """l / r  向对应方向走一格（看实际方向辨认两端）
L / R  确认当前为 l / r 方向终点，不再往该端走
ref 30  已从首端转过约 30°，用该距离估算比例
reuse  实机重新确认首端后使用已保存的行程比例
go 120  目标绝对角度（L=0°，R=180°）   by -20  相对向 L 走 20°
center  中点    p  查看位置    stop 或 Ctrl+C  锁定急停    q  退出
每次只在现场观察时操作。未到挡块前留余量，卡住、丢步或线束紧立即急停。"""


class Scale:
    def __init__(self, state):
        self.pos = state["offset"]
        self.lo = state["low"] if state["left"] else None
        self.hi = state["high"] if state["right"] else None
        self.remaining = state["remaining"]
        self.full = self.lo is not None and self.hi is not None
        self.pitch = 180 / (self.hi - self.lo) if self.full else None

    def reference(self, degrees):
        if self.full or (self.lo is None and self.hi is None):
            raise ValueError("请先标记一端，标完两端后无需参考角。")
        n = self.pos - self.lo if self.lo is not None else self.hi - self.pos
        if n < 3 or not 15 <= degrees <= 165 or not 4 <= 180*n/degrees <= 128:
            raise ValueError("至少走三格，参考角应在 15° 至 165°，估算总行程应为 4 至 128 格。")
        self.pitch = degrees / n

    def angle(self, pos):
        if self.lo is not None:
            return (pos - self.lo) * self.pitch
        return 180 - (self.hi - pos) * self.pitch

    def target(self, command):
        if command in ("l", "r"):
            goal = self.pos + (1 if command == "r" else -1)
        else:
            if not self.pitch:
                raise ValueError("先标一端并用 ref 指定已走角度，或标完两端。")
            current = self.angle(self.pos)
            if command == "center":
                degrees = 90
            elif command.startswith("go "):
                degrees = float(command[3:])
            elif command.startswith("by "):
                degrees = current + float(command[3:])
            else:
                raise ValueError("未知命令，输入 ? 查看帮助。")
            if not 0 <= degrees <= 180:
                raise ValueError("超出 0° 至 180°。")
            if self.full:
                goal = self.lo + round(degrees * (self.hi - self.lo) / 180)
            elif self.lo is not None:
                goal = self.lo + round(degrees / self.pitch)
            else:
                goal = self.hi - round((180 - degrees) / self.pitch)
            if self.full and not self.lo < goal < self.hi:
                raise ValueError("目标在端点保护区，请选择向内至少一格的位置。")
            if not self.full:
                # Keep the last 30 estimated degrees for manual observation.
                if self.lo is not None:
                    goal = min(goal, self.lo + math.floor(150/self.pitch))
                else:
                    goal = max(goal, self.hi - math.floor(150/self.pitch))
        if (abs(goal) > 128 or (self.lo is not None and goal > self.lo+128)
                or (self.hi is not None and goal < self.hi-128)):
            raise ValueError("达到软件行程上限，请停止并反馈，不要据此标记机械端点。")
        if abs(goal - self.pos) > self.remaining:
            raise ValueError("超出本次会话余量。")
        if self.lo is not None and (goal <= self.lo or
                                    (not self.full and goal < self.pos)):
            raise ValueError("左端保护或标定方向限制。")
        if self.hi is not None and (goal >= self.hi or
                                    (not self.full and goal > self.pos)):
            raise ValueError("右端保护或标定方向限制。")
        return goal

    def describe(self):
        text = f"位置 {self.pos:+d} 格  L={self.lo} R={self.hi}  剩余指令 {self.remaining}"
        if self.pitch:
            text += f"  估计 {self.angle(self.pos):.1f}°，每格 {self.pitch:.2f}°"
        if self.full:
            text += f"  中点 {(self.lo+self.hi)/2:g} 格，允许 [{self.lo+1}, {self.hi-1}] 格"
        return text


def read_state():
    fields = (PAN / "calibration_state").read_text().split()
    state = {key: int(val) for key, val in (x.split("=") for x in fields)}
    if state["stopped"]:
        raise SystemExit("已锁定。请核对机械位置，不可继续沿用计数。")
    return state


def apply(state, cmd, live):
    after = state.copy()
    if cmd in ("L", "R"):
        side, bound = ("left", "low") if cmd == "L" else ("right", "high")
        if state[side]:
            raise ValueError("该端已锁定。")
        after[side], after[bound] = 1, state["offset"]
        if after["left"] and after["right"] and not 4 <= after["high"]-after["low"] <= 128:
            raise ValueError("总行程不在 4 至 128 格内。")
        wire = "mark-" + side
    else:
        after["offset"] = Scale(state).target(cmd)
        after["remaining"] -= 1
        wire = "cal-left4" if cmd == "l" else "cal-right4"
    if live:
        if read_state() != state:
            raise RuntimeError("状态已改变")
        (PAN / "check").write_text(wire)
        if read_state() != after:
            raise RuntimeError("指令计数不符")
        if cmd in ("l", "r"):
            time.sleep(.25)
    return after


def save_span(scale):
    # Persist only scale, never restore an absolute position from disk.
    PROFILE.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    tmp = PROFILE.with_suffix(".tmp")
    tmp.write_text(json.dumps({"version": 1, "jog_units": 4, "span": scale.hi-scale.lo,
                               "nominal_degrees": 180, "margin": 1}) + "\n")
    tmp.replace(PROFILE)


def ask(prompt):
    if sys.stdin.isatty() and sys.platform == "linux":
        import termios
        termios.tcflush(sys.stdin.fileno(), termios.TCIFLUSH)
    return input(prompt).strip()


def session(live):
    state = read_state() if live else dict(offset=0, low=0, high=0, left=0, right=0,
                                           remaining=384, stopped=0)
    scale = Scale(state)
    print("实机标定" if live else "模拟模式，未连接电机")
    print(HELP)
    while True:
        print(scale.describe())
        cmd = ask("云台 > ")
        if cmd == "q":
            return
        if cmd == "stop":
            raise KeyboardInterrupt
        if cmd in ("p", ""):
            if live and read_state() != state:
                raise RuntimeError("状态已改变")
            continue
        if cmd == "?":
            print(HELP)
            continue
        try:
            if cmd in ("L", "R"):
                if ask(f"确认 {cmd} 端位置，输入 {cmd} 再回车 > ") != cmd:
                    continue
                state = apply(state, cmd, live)
                scale = Scale(state)
                if scale.full and live:
                    save_span(scale)
                    print("已保存行程。当前位置仍在端点，请向内走一格。")
                continue
            if cmd.startswith("ref "):
                scale.reference(float(cmd[4:]))
                continue
            if cmd == "reuse" and live:
                if not PROFILE.is_file():
                    raise ValueError("未保存过行程，请先完成一次双端标定。")
                saved = json.loads(PROFILE.read_text())
                if (scale.full or (scale.lo is None and scale.hi is None) or
                        type(saved.get("span")) is not int or not 4 <= saved["span"] <= 128 or
                        saved.get("version") != 1 or saved.get("jog_units") != 4):
                    raise ValueError("须先确认一个端点并有匹配的历史行程。")
                scale.pitch = 180 / saved["span"]
                continue
            goal = scale.target(cmd)
            if goal == scale.pos:
                print("无需移动或已到估算保护区，请按需单格微调。")
                continue
            if cmd not in ("l", "r"):
                print(f"实际目标 {goal:+d} 格，约 {scale.angle(goal):.1f}°。每批最多五格。")
            step = "r" if goal > scale.pos else "l"
            while goal != scale.pos:
                count = min(5, abs(goal - scale.pos))
                if cmd not in ("l", "r") and ask(f"现场确认 {step} 方向 {count} 格有余量，输入 y 继续，其他键取消 > ") != "y":
                    break
                for _ in range(count):
                    state = apply(state, step, live)
                    scale.pos, scale.remaining = state["offset"], state["remaining"]
                    print(f"{scale.pos:+d} 格", flush=True)
        except ValueError as exc:
            print(exc)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true", help="实机标定，必须有人观察")
    args = parser.parse_args()
    if args.live:
        import fcntl
        if not sys.stdin.isatty() or (PAN / "driver").resolve().name != "e11-pan":
            parser.error("需要板上交互终端和 e11-pan 驱动")
        lock = open("/run/e11-pan-calibrate.lock", "a")
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    try:
        session(args.live)
    except (KeyboardInterrupt, EOFError, OSError, RuntimeError) as exc:
        if args.live:
            (PAN / "stop").write_text("stop")
        raise SystemExit(f"已中止，请检查位置。{exc}") from exc


if __name__ == "__main__":
    main()
