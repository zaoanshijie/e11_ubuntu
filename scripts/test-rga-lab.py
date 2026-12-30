#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Test E11 RGB24 -> NV12 scaling with synthetic bars; no camera or files."""
from pathlib import Path
import subprocess


def irq():
    for line in Path('/proc/interrupts').read_text().splitlines():
        if 'fdeb0000.rga' in line:
            counts = line.split()[1:]
            total = 0
            for field in counts:
                if not field.isdecimal():
                    break
                total += int(field)
            return total
    raise SystemExit('No E11 RGA IRQ')


nodes = [p.parent.name for p in Path('/sys/class/video4linux').glob('video*/name')
         if p.read_text().strip() == 'rockchip-rga']
if len(nodes) != 1:
    raise SystemExit(f'Expected one RGA node, got {nodes}')
colors = [(255, 0, 0), (0, 255, 0), (0, 0, 255), (255, 255, 255)]
# BT.601 full range, not studio swing.
expected = [(76, 85, 255), (150, 44, 21), (29, 255, 107), (255, 128, 128)]
for w, h in [(320, 240), (480, 270)]:
    row = b''.join(bytes(c) * (w // 2) for c in colors)
    n = 8
    before = irq()
    proc = subprocess.run(['v4l2-ctl', '-d', '/dev/' + nodes[0],
        f'--set-fmt-video-out=width={2*w},height={2*h},pixelformat=RGB3',
        f'--set-fmt-video=width={w},height={h},pixelformat=NV12',
        '--stream-out-mmap=3', '--stream-mmap=3', '--stream-from=-',
        '--stream-to=-', f'--stream-count={n}'], input=row * (2*h*(n+4)),
        stdout=subprocess.PIPE, timeout=12, check=True)
    delta = irq() - before
    size = w*h*3//2
    if len(proc.stdout) != n*size or delta < n:
        raise SystemExit(f'bytes={len(proc.stdout)} expected={n*size} IRQ delta={delta}')
    for frame in range(n):
        buf = proc.stdout[frame*size:(frame+1)*size]
        for y in (h//4, 3*h//4):
            for i, ref in enumerate(expected):
                x = (2*i+1)*w//8
                uv = w*h + (y//2)*w + (x & ~1)
                got = (buf[y*w+x], buf[uv], buf[uv+1])
                if any(abs(a-b) > 5 for a, b in zip(got, ref)):
                    raise SystemExit(f'frame={frame} bar={i} YUV={got} expected={ref}')
    print(f'{nodes[0]} NV12 {w}x{h}: {n} frames OK, IRQ delta={delta}')
