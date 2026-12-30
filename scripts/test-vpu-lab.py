#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""E11 Hantro H.264: FFmpeg + GStreamer core, h264parse and v4l2codecs."""
from pathlib import Path
import subprocess as sp


def irq():
    for line in Path('/proc/interrupts').read_text().splitlines():
        if line.endswith('fdea0000.video-codec'):
            return sum(map(int, line.split()[1:5]))  # RK3566: four CPUs
    raise SystemExit('No E11 Hantro IRQ')


def run(args, data=None):
    return sp.run(args.split(), input=data, stdout=sp.PIPE, timeout=30, check=True).stdout


ff = 'ffmpeg -nostdin -v error -xerror '
for size, count in [('320x240', 30), ('1280x720', 12), ('1920x1088', 6)]:
    w, h = map(int, size.split('x'))
    stream = run(ff + f'-f lavfi -i testsrc2=size={size}:rate=30 -frames:v {count} '
                 '-c:v libx264 -preset ultrafast -profile:v baseline -g 5 -bf 0 -f h264 pipe:1')
    ref = run(ff + '-c:v h264 -f h264 -i pipe:0 -pix_fmt nv12 -f rawvideo pipe:1', stream)
    before = irq()
    hw = run('gst-launch-1.0 -q fdsrc fd=0 ! h264parse ! v4l2slh264dec ! '
             'video/x-raw,format=NV12 ! fdsink fd=1 sync=false', stream)
    delta = irq() - before
    print(f'{size}: bytes={len(hw)} frames={count} IRQ +{delta}', flush=True)
    # Hantro appends motion-vector workspace to macroblock-aligned frames.
    size = w*h*3//2
    stride = len(hw)//count
    if len(hw)%count or stride not in (size, size+w*h//4+32):
        raise SystemExit(f'Unexpected buffer length {stride}')
    pixels = b''.join(hw[i:i+size] for i in range(0,len(hw),stride))
    if len(ref) != size*count or pixels != ref or delta < count:
        raise SystemExit('Frame length, NV12 comparison or IRQ check failed')
    print('NV12 identical')
