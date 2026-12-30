#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Run on E11 with both lab modules loaded. Discard all pixels on device.
set -euo pipefail
m=${MEDIA:-/dev/media0}
media-ctl -d "$m" -e e11-gc2083 >/dev/null
v=$(media-ctl -d "$m" -e rkcif-mipi0-id0)
for entity in 'dw-mipi-csi2rx fdfb0000.csi' rkcif-mipi0; do
    media-ctl -d "$m" -V "\"$entity\":0 [fmt:SRGGB10_1X10/1920x1080 field:none]"
done
v4l2-ctl -d "$v" --set-fmt-video=width=1920,height=1080,pixelformat=RG10
for n in 15 15 15 300; do
    timeout 60 v4l2-ctl -d "$v" --stream-mmap=4 --stream-count="$n" --stream-to=- | python3 -c '
import sys
size = 1920*1080*2
count = int(sys.argv[1])
for i in range(count):
    frame = sys.stdin.buffer.read(size)
    if len(frame) != size:
        sys.exit(f"short frame {i}: {len(frame)} bytes")
    samples = memoryview(frame).cast("H")[::997]
    if max(samples) > 1023 or min(samples) == max(samples):
        sys.exit(f"invalid RAW10 samples at frame {i}")
if sys.stdin.buffer.read(1):
    sys.exit("unexpected trailing data")
print(f"{count} complete RG10 frames on {sys.argv[2]}")' "$n" "$v"
done
