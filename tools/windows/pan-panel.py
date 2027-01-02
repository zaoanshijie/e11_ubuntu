#!/usr/bin/env python3
"""E11 manual pan panel. No arguments = simulated device."""
import argparse
from datetime import datetime
import json
from pathlib import Path
import queue
import runpy
import subprocess
import threading
import tkinter as tk
from tkinter import messagebox, ttk

cal = runpy.run_path(str(Path(__file__).resolve().parents[1] / "e11-pan-calibrate.py"))
Scale = cal["Scale"]
apply = cal["apply"]


def fresh_state():
    return dict(offset=0, low=0, high=0, left=0, right=0, remaining=384, stopped=0)


def archive_result(path):
    if path.is_file():
        stamp = datetime.now().strftime("%Y%m%d-%H%M%S-%f")
        path.rename(path.with_name(f"{path.stem}-invalid-{stamp}{path.suffix}"))


def report(s):
    if not s.full:
        raise ValueError("尚未标完两端")
    return (f"E11 水平云台人工标定 | L={s.lo} 格，R={s.hi} 格，跨距 {s.hi-s.lo} 格\n"
            f"每格 4 指令单位，按 180° 估算 {s.pitch:.3f}°/格，中点 {(s.lo+s.hi)/2:g} 格\n"
            f"软件范围 [{s.lo+1}, {s.hi-1}] 格，记录时位置 {s.pos} 格，约 {s.angle(s.pos):.1f}°")


def resume_state(state):
    if not (state["left"] and state["right"] and not state["stopped"]
            and -64 <= state["low"] < 0 and state["high"] == state["offset"]
            and state["high"] - state["low"] == 64):
        raise ValueError("旧端点或当前位置不匹配，不能续标。")
    return dict(state, right=0, high=0, remaining=192)


class Panel:
    def __init__(self, root, host, output, resume=False):
        self.resume = resume
        self.root, self.host, self.output = root, host, output
        self.state = self.scale = self.goal = self.proc = None
        self.busy = self.cancelled = False
        self.events = queue.Queue()
        root.title("E11  |  水平云台标定")
        root.resizable(False, False)
        root.protocol("WM_DELETE_WINDOW", self.close)
        root.bind("<Escape>", lambda e: self.cancel())
        frame = ttk.Frame(root, padding=20)
        frame.pack()
        self.title = ttk.Label(frame, text="E11    水平云台标定    /    " + ("实机" if host else "模拟练习"),
                               font=("Microsoft YaHei", 16, "bold"))
        self.title.pack(anchor="w")
        self.info = tk.StringVar(value="连接中，尚未发送运动指令…")
        ttk.Label(frame, textvariable=self.info, font=("Microsoft YaHei", 11),
                  wraplength=540, justify="left").pack(anchor="w", pady=10)
        self.bar = ttk.Progressbar(frame, maximum=180, length=540)
        self.bar.pack(fill="x")
        self.note = tk.StringVar(value="")
        ttk.Label(frame, textvariable=self.note, foreground="#005b69", wraplength=540,
                  justify="left").pack(anchor="w", pady=10)
        self.buttons = []
        def row(label):
            f = ttk.LabelFrame(frame, text=label, padding=8)
            f.pack(fill="x", pady=4)
            return f
        def button(f, text, fn):
            b = ttk.Button(f, text=text, command=fn)
            b.pack(side="left", expand=True, fill="x", padx=3)
            self.buttons.append(b)
        f = row("1   观察镜头，每次走一格。在最后一个可自由到达的位置标记端点")
        for key, title in [("l", "← L 一格"), ("L", "标记 L 端"), ("R", "标记 R 端"), ("r", "R 一格 →")]:
            button(f, title, lambda k=key: self.command(k))
        f = row("2   只标一端时，可先走至少 3 格，再输入从该端已转过的角度")
        self.ref = ttk.Entry(f, width=8)
        self.ref.pack(side="left")
        button(f, "设为参考角度（°）", self.reference)
        if host:
            button(f, "复用已确认跨度", self.reuse_span)
        f = row("3   按角度移动    L = 0°    中点 = 90°    R = 180°")
        self.deg = ttk.Entry(f, width=8)
        self.deg.pack(side="left")
        button(f, "到指定角度", lambda: self.command("go " + self.deg.get()))
        button(f, "相对移动 ±°", lambda: self.command("by " + self.deg.get()))
        button(f, "回中", lambda: self.command("center"))
        f = row("4   标完两端自动保存。关闭窗口不会回位")
        button(f, "复制标定结果", self.copy)
        button(f, "清除标定", self.clear)
        self.stop = tk.Button(f, text="停止后续动作  Esc", bg="#aa2335", fg="white",
                              command=self.cancel)
        self.stop.pack(side="left", expand=True, fill="x", padx=3)
        ttk.Label(frame, text="每批最多 5 格。Esc 取消后续点动，当前格可能走完。异常请立即断电。",
                  foreground="#86212e").pack(anchor="w", pady=(10, 0))
        if host:
            self.proc = subprocess.Popen(
                ["ssh", "-T", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=yes",
                 "-o", "ConnectTimeout=6", "-o", "ServerAliveInterval=5",
                 "-o", "ServerAliveCountMax=2", host,
                 "python3 -u ~/.local/share/e11-pan-cal10/pan_bridge.py"],
                stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        self.send("status")

    def enable(self, value):
        for button in self.buttons:
            button.configure(state="normal" if value else "disabled")

    def close(self):
        self.cancelled = True
        if self.proc:
            self.proc.terminate()
        self.root.destroy()

    def cancel(self):
        self.cancelled = True
        self.goal = None
        self.note.set("已取消后续移动，核对位置后可重新操作。")

    def clear(self):
        if self.busy or self.state is None:
            return
        msg = ("确认镜头已停稳、两侧有余量，且需要从头标定？\n"
               "将清除两个端点、参考角和位置计数，当前位置记为 0 格。\n"
               "旧结果会归档。不会转动镜头，也不会自动回中。")
        if not messagebox.askyesno("清除标定", msg, default="no"):
            return
        self.cancelled = False
        self.goal = None
        self.batch = 0
        self.note.set("正在清除标定，请保持供电并等待状态确认。")
        self.send("clear")

    def send(self, key):
        self.busy = True
        self.enable(False)
        def worker():
            try:
                if self.proc:
                    self.proc.stdin.write(key + "\n")
                    self.proc.stdin.flush()
                    raw = self.proc.stdout.readline()
                    if not raw:
                        raise RuntimeError("连接关闭或设备拒绝指令。请检查串口、驱动及当前位置。")
                    state = json.loads(raw)
                elif key in ("status", "clear"):
                    state = fresh_state()
                else:
                    state = resume_state(self.state) if key == "resume" else apply(self.state, key, False)
                self.events.put(state)
            except Exception as exc:
                self.events.put(exc)
        threading.Thread(target=worker, daemon=True).start()
        self.root.after(60, self.receive, key)

    def receive(self, key):
        try:
            state = self.events.get_nowait()
        except queue.Empty:
            self.root.after(60, self.receive, key)
            return
        try:
            if isinstance(state, Exception):
                raise state
            if key == "status" and self.resume:
                self.resume = False
                if state["right"]:
                    resume_state(state)
                    msg = (f"左端 {state['low']}，旧右端 {state['high']}。\n"
                           "请确认镜头自上次标记后未移动、未断电，右端仍有余量。\n"
                           "将更换内存中的云台模块，保留左端及计数，清除旧右端。不会转动。")
                    if not messagebox.askyesno("继续右端标定", msg, default="no"):
                        self.close()
                        return
                    self.state = state
                    self.note.set("正在载入续标模块，请保持供电。")
                    self.send("resume")
                    return
                if not state["left"] or state["offset"] - state["low"] < 64:
                    raise ValueError("未找到可继续的左端记录。")
            expected = (fresh_state() if key == "clear" else
                        resume_state(self.state) if key == "resume" else
                        apply(self.state, key, False) if key != "status" else state)
            if state["stopped"] or state != expected:
                raise RuntimeError("设备已锁定或计数不一致。请检查机械位置。")
            self.state = state
            if key in ("l", "r"):
                self.scale.pos = state["offset"]
                self.scale.remaining = state["remaining"]
            else:
                self.scale = Scale(state)
            self.show()
            if key == "clear":
                self.ref.delete(0, "end")
                self.deg.delete(0, "end")
                if self.host:
                    archive_result(self.output)
                self.note.set("已清除标定。0 格仅为当前起点，尚未确定中点。请重新标记两端。")
            if self.scale.full and self.host and key != "status":
                tmp = self.output.with_suffix(".tmp")
                tmp.write_text(report(self.scale) + "\n", encoding="utf-8-sig")
                tmp.replace(self.output)
        except Exception as exc:
            self.note.set("已暂停，请勿重复发送命令。" + str(exc))
            self.stop.configure(state="disabled")
            return
        if self.goal is not None and self.goal != self.scale.pos and not self.cancelled:
            self.root.after(350, self.advance)
        else:
            self.finish()

    def show(self):
        s = self.scale
        self.info.set(s.describe().replace("None", "未标"))
        self.bar["value"] = max(0, min(180, s.angle(s.pos))) if s.pitch else 0
        if s.full:
            self.note.set("两端已标定。两端各留一格。" + ("结果文件 " + str(self.output) if self.host else "模拟不保存。"))
        elif s.lo is not None and s.pos - s.lo >= 64:
            self.note.set(f"从 L 已走 {s.pos-s.lo} 格。请逐格向 R 移动，确认实际余量后再标记 R。")
        elif s.lo is not None or s.hi is not None:
            self.note.set("向另一端走。参考比例仅供估算，最后约 30° 请逐格微调。" if s.pitch else
                          "只允许向另一端移动。可以逐格走，也可设置参考角。")
        else:
            self.note.set("未标定。请先确认 L 和 R 的真实转向，任选一端开始。")

    def finish(self):
        self.goal = None
        self.busy = False
        self.enable(True)
        if self.cancelled:
            self.note.set("已停止后续动作，请检查实际位置。")

    def reuse_span(self):
        try:
            path = self.output.with_name("e11-pan-span.json")
            profile = json.loads(path.read_text(encoding="utf-8-sig"))
            if not isinstance(profile, dict) or type(profile.get("span")) is not int:
                raise ValueError("行程文件格式错误")
            span = profile["span"]
            if (not 4 <= span <= 128 or profile.get("jog_units") != 4
                    or profile.get("nominal_degrees") != 180 or profile.get("version") != 1):
                raise ValueError("行程文件与当前控制模式不匹配")
            s = self.scale
            if s.full or (s.lo is None and s.hi is None):
                raise ValueError("仅在重新标记一端后使用。双端已标定时自动使用本次跨度。")
            if s.pos not in (s.lo, s.hi):
                raise ValueError("仅在刚标记的端点处复用跨度。")
            if messagebox.askyesno("复用已确认跨度",
                                   f"确认是同一台设备且当前端点已核实？将按 {span} 格估算 180°，不转动镜头。",
                                   default="no"):
                s.pitch = 180 / span
                self.show()
        except (OSError, ValueError) as exc:
            messagebox.showwarning("复用跨度", str(exc))

    def reference(self):
        try:
            self.scale.reference(float(self.ref.get()))
            self.show()
        except ValueError as exc:
            messagebox.showwarning("参考角度", str(exc))

    def copy(self):
        try:
            data = report(self.scale)
            self.root.clipboard_clear()
            self.root.clipboard_append(("" if self.host else "模拟数据，不能用于实机。\n") + data)
            self.note.set("已复制，请粘贴到聊天中。")
        except ValueError as exc:
            messagebox.showwarning("标定结果", str(exc))

    def command(self, cmd):
        if self.busy:
            return
        self.cancelled = False
        try:
            if cmd in ("L", "R"):
                apply(self.state, cmd, False)
                span = (self.scale.pos - self.scale.lo if cmd == "R" and self.scale.lo is not None
                        else self.scale.hi - self.scale.pos if cmd == "L" and self.scale.hi is not None else 0)
                if span in (64, 128) and not messagebox.askyesno(
                        "核实实际位置", "该格数恰好与软件上限重合。请确认已实际到端，未因软件拒绝而误标。", default="no"):
                    return
                if messagebox.askyesno("确认端点", f"当前位置是 {cmd} 方向最后可达位置，且没有丢步？误标后需清除并重新标定。", default="no"):
                    self.send(cmd)
                return
            goal = self.scale.target(cmd)
            if goal == self.scale.pos:
                self.note.set("目标不足一格或已到估算保护区，请逐格微调。")
                return
            self.goal = goal
            self.batch = 1 if cmd in ("l", "r") else 0
            self.advance()
        except ValueError as exc:
            messagebox.showwarning("无法执行", str(exc))

    def advance(self):
        if self.cancelled or self.goal is None:
            self.finish()
            return
        delta = self.goal - self.scale.pos
        key = "r" if delta > 0 else "l"
        if not self.batch:
            self.batch = min(5, abs(delta))
            msg = (f"目标约 {self.scale.angle(self.goal):.1f}°，还需 {abs(delta)} 格。\n"
                   f"本批向 {key.upper()} 走 {self.batch} 格。确认这段有余量且现场有人观察？")
            if not messagebox.askyesno("确认本批行程", msg, default="no") or self.cancelled:
                self.finish()
                return
        self.batch -= 1
        self.note.set(f"向 {key.upper()} 移动中，Esc 取消后续动作。")
        self.send(key)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", help="SSH build host, omit for simulation")
    parser.add_argument("--resume-right", action="store_true", help="Continue from the old 64-jog cap")
    parser.add_argument("--output", type=Path, default=Path.cwd() / "e11-pan-result.txt")
    args = parser.parse_args()
    root = tk.Tk()
    Panel(root, args.host, args.output, args.resume_right)
    root.mainloop()
