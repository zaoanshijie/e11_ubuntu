#!/bin/sh
set -eu
cmp vi.dtb /boot/dtb/rockchip/rk3566-e11-vi57.dtb
cmp backup-prebus/fnEnv.txt /boot/fnEnv.txt.prebus57
D=/usr/local/lib/e11-gc2083
install -d "$D" /usr/local/sbin
install -m644 e11gc.ko rockchip-cif.ko dw-mipi-csi2rx.ko "$D/"
install -m755 develop utils/usr/bin/media-ctl utils/usr/bin/v4l2-ctl "$D/"
install -m644 utils/usr/lib/aarch64-linux-gnu/libv4l2.so.0 utils/usr/lib/aarch64-linux-gnu/libv4lconvert.so.0 "$D/"
install -m755 e11-camera /usr/local/sbin/
install -m644 e11-gc2083.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now e11-gc2083.service
