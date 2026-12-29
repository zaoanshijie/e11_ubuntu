#!/bin/bash
set -euo pipefail
cd /home/admin/e11-camera57
test -e /proc/device-tree/e11-camera-test
umask 077
dest=$PWD/e11-57-$(date +%Y%m%d-%H%M%S).tar.gz
tar -C / -czf "$dest" boot/fnEnv.txt boot/fnEnv.txt.preio57 boot/dtb/rockchip/rk3566-e11-{io,vi}57.dtb usr/local/lib/e11-gc2083 usr/local/sbin/e11-{camera,pan,io-start,snap} usr/local/bin/e11-volkeys.py etc/asound.conf etc/systemd/system/e11-{io,power,snap,rtsp,gc2083,volkeys}.service etc/systemd/system/e11-gc2083.service.d
gzip -t "$dest"
sha256sum "$dest"
chown admin "$dest"
