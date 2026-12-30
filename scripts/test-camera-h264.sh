#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Run after test-camera-lab.sh configures the graph. No files or network output.
set -euo pipefail
rgb=${1:-./rgb-lab}
"$rgb" --selftest
v=$(media-ctl -d "${MEDIA:-/dev/media0}" -e rkcif-mipi0-id0)
timeout -k 3 25 "$rgb" "$v" |
    ffmpeg -nostdin -v error -xerror -f rawvideo -pix_fmt rgb24 -s 960x540 -r 15 -i pipe:0 \
        -pix_fmt yuv420p -c:v libx264 -preset ultrafast -tune zerolatency -f h264 pipe:1 |
    ffmpeg -nostdin -v error -xerror -f h264 -i pipe:0 -fps_mode passthrough -progress pipe:1 -f null - |
    awk -F= '$1=="frame" {n=$2} $0=="progress=end" {ok=1} END {print "decoded frames=" n; exit !(ok && n==75)}'
