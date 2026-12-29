#!/bin/sh
set -eu
export LD_LIBRARY_PATH=$PWD/utils/usr/lib/aarch64-linux-gnu
export PATH=$PWD/utils/usr/bin:$PATH
media-ctl -V '"dw-mipi-csi2rx fdfb0000.csi":0 [fmt:SRGGB10_1X10/1920x1080 field:none]'
media-ctl -V '"rkcif-mipi0":0 [fmt:SRGGB10_1X10/1920x1080 field:none]'
media-ctl -p | grep -E 'entity |fmt:|device node'
umask 077
timeout 8 v4l2-ctl -d /dev/video0 --set-fmt-video=width=1920,height=1080,pixelformat=RG10 --get-fmt-video --stream-mmap=4 --stream-count=3 --stream-to=/tmp/e11sample.raw
