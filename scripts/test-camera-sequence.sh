#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Run after test-camera-lab.sh. v4l2-ctl emits only buffer metadata.
set -euo pipefail
export LC_ALL=C
m=${MEDIA:-/dev/media0}
media-ctl -d "$m" -e e11-gc2083 >/dev/null
v=$(media-ctl -d "$m" -e rkcif-mipi0-id0)
fmt=$(v4l2-ctl -d "$v" --get-fmt-video)
[[ $fmt == *1920/1080* && $fmt == *RG10* ]]
for frames in 30 30 900; do
    timeout 50 v4l2-ctl -d "$v" --stream-mmap=4 --stream-count="$frames" --verbose 2>&1 |
        python3 -c '
import re, sys
want = int(sys.argv[1])
pattern = re.compile(r"seq:\s*(\d+) bytesused:\s*(\d+) ts:\s*([0-9.]+)")
seen = 0
worst = 0
for line in sys.stdin:
    if "cap dqbuf:" not in line:
        continue
    match = pattern.search(line)
    if not match or "error" in line.lower():
        sys.exit(line.strip())
    seq, size, stamp = match.groups()
    seq, stamp = int(seq), float(stamp)
    if int(size) != 4147200:
        sys.exit(f"Bad frame size at {seq}: {size}")
    if not seen:
        first = stamp
    else:
        if seq != previous + 1 or stamp <= last:
            sys.exit(f"Discontinuity: {previous}@{last} -> {seq}@{stamp}")
        worst = max(worst, stamp - last)
    previous, last = seq, stamp
    seen += 1
if seen != want:
    sys.exit(f"Received {seen}/{want} buffers")
print(f"{seen} buffers, {(seen-1)/(last-first):.2f} fps, max gap {worst*1000:.2f} ms")
' "$frames"
done
