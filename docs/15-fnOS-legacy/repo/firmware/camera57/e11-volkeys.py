#!/usr/bin/env python3
"""
E11 实体音量键 -> ALSA 音量。

adc-keys 驱动把三个按键变成 input 事件：
    KEY_VOLUMEUP   = 115   音量 +
    KEY_VOLUMEDOWN = 114   音量 -
    KEY_MICMUTE    = 248   静音切换

这个守护进程读 /dev/input/eventN，收到按键就调 ACM8623 的音量寄存器。

音量寄存器 0x0F/0x10，0x00=-104dB，0xD0(208)=0dB，0xFF=+24dB，步进 0.5dB。
上限卡在 0dB（208）—— 这台机器 0dB 吵得刺耳，不让用户按到 +24dB。
"""
import errno
import os
import re
import struct
import subprocess
import sys
import time

# ---- 按键码（linux/input-event-codes.h）----
KEY_VOLUMEDOWN = 114
KEY_VOLUMEUP = 115
KEY_MICMUTE = 248

EV_KEY = 0x01
EV_SYN = 0x00

# ---- 音量范围（寄存器原始值）----
VOL_MIN = 0
VOL_MAX = 208          # 0xD0 = 0 dB
VOL_STEP = 6           # 6 × 0.5dB = 3 dB / 次
VOL_DEFAULT = 128      # 0x80 = -40 dB

CARD = "rockchipi2s1sou"
CTRL_L = "Playback Volume Left"
CTRL_R = "Playback Volume Right"

# ---- input_event 结构体 ----
# 6.x 内核：__kernel_ulong_t __sec, __usec; __u16 type; __u16 code; __s32 value
# aarch64 上是 8+8+2+2+4 = 24 字节
EV_FMT = "llHHi"
EV_SIZE = struct.calcsize(EV_FMT)


def log(msg):
    print("[volkeys] %s" % msg, flush=True)


def find_adc_keys():
    """按名字找 adc-keys 的 event 设备，返回路径或 None。"""
    base = "/sys/class/input"
    if not os.path.isdir(base):
        return None
    for name in sorted(os.listdir(base)):
        if not name.startswith("event"):
            continue
        try:
            with open(os.path.join(base, name, "device", "name")) as f:
                dev_name = f.read().strip()
        except (IOError, OSError):
            continue
        if dev_name == "adc-keys":
            return "/dev/input/%s" % name
    return None


def amixer(*args):
    """跑 amixer，返回 (ok, stdout)。"""
    try:
        p = subprocess.run(
            ["amixer", "-c", CARD] + list(args),
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=5)
        return p.returncode == 0, p.stdout.decode("utf-8", "replace")
    except (OSError, subprocess.SubprocessError) as e:
        return False, str(e)


def get_volume():
    ok, out = amixer("cget", "name=%s" % CTRL_L)
    if not ok:
        return None
    m = re.search(r":\s*values=(\d+)", out)
    return int(m.group(1)) if m else None


def set_volume(v):
    v = max(VOL_MIN, min(VOL_MAX, int(v)))
    ok, out = amixer("cset", "name=%s" % CTRL_L, str(v))
    if not ok:
        log("写左声道失败: %s" % out.strip())
        return None
    amixer("cset", "name=%s" % CTRL_R, str(v))
    return v


def db_of(v):
    return -104.0 + v * 0.5


def main():
    log("启动，input_event 大小 %d B" % EV_SIZE)

    # ---- 等按键设备出现 ----
    dev = None
    for _ in range(120):
        dev = find_adc_keys()
        if dev:
            break
        time.sleep(1)
    if not dev:
        log("!! 找不到 adc-keys 输入设备，退出")
        return 1
    log("找到按键设备: %s" % dev)

    # ---- 打开设备（可能被 udev 独占，重试）----
    fd = None
    for _ in range(60):
        try:
            fd = os.open(dev, os.O_RDONLY | os.O_NONBLOCK)
            break
        except OSError as e:
            if e.errno in (errno.EACCES, errno.EBUSY):
                time.sleep(1)
                continue
            log("!! 打开 %s 失败: %s" % (dev, e))
            return 1
    if fd is None:
        log("!! 一直打不开 %s" % dev)
        return 1

    cur = get_volume()
    if cur is None:
        log("!! 读不到音量控件，amixer 有问题")
        return 1
    log("当前音量 %d (%.1f dB)" % (cur, db_of(cur)))

    muted = False
    saved = cur
    log("就绪：音量+ / 音量- 每次 %d dB，麦克风键（接听键）拍照" % (VOL_STEP * 0.5))

    buf = b""
    while True:
        try:
            chunk = os.read(fd, EV_SIZE * 32)
        except OSError as e:
            if e.errno in (errno.EAGAIN, errno.EWOULDBLOCK):
                time.sleep(0.02)
                continue
            if e.errno == errno.ENODEV:
                log("设备消失，重新查找...")
                os.close(fd)
                time.sleep(2)
                dev = find_adc_keys()
                if not dev:
                    time.sleep(2)
                    continue
                fd = os.open(dev, os.O_RDONLY | os.O_NONBLOCK)
                log("重新打开 %s" % dev)
                continue
            log("!! 读失败: %s" % e)
            return 1

        if not chunk:
            time.sleep(0.02)
            continue

        buf += chunk
        while len(buf) >= EV_SIZE:
            ev, buf = buf[:EV_SIZE], buf[EV_SIZE:]
            _sec, _usec, typ, code, value = struct.unpack(EV_FMT, ev)

            if typ != EV_KEY:
                continue
            # value: 1=按下 2=长按重复 0=松开
            # 长按重复也处理，这样按住不放能连续调
            if value == 0:
                continue

            if code == KEY_VOLUMEUP:
                if muted:
                    muted = False
                    log("取消静音")
                new = set_volume((saved if muted else cur) + VOL_STEP)
                if new is not None:
                    cur = new
                    saved = new
                    log("音量 + -> %d (%.1f dB)" % (cur, db_of(cur)))

            elif code == KEY_VOLUMEDOWN:
                if muted:
                    muted = False
                    log("取消静音")
                new = set_volume((saved if muted else cur) - VOL_STEP)
                if new is not None:
                    cur = new
                    saved = new
                    log("音量 - -> %d (%.1f dB)" % (cur, db_of(cur)))

            elif code == KEY_MICMUTE and value == 1:
                log("拍照")
                subprocess.run(["systemctl","--no-block","start","e11-snap.service"],check=False)


if __name__ == "__main__":
    sys.exit(main())
