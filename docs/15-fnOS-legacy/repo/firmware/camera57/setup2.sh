#!/bin/sh
set -eu
umask 077
D=/usr/local/lib/e11-gc2083
python3 - <<'PY'
import sqlite3
with sqlite3.connect('file:/vol1/@appdata/easynvr/configs/data.db?mode=ro',uri=True) as src,sqlite3.connect('phase2-backup/nvr-before.db') as dst:
 src.backup(dst)
 print(dst.execute('pragma quick_check').fetchone())
PY
cp -a /vol1/@appdata/easynvr/configs/config.toml phase2-backup/
install -m755 render "$D/develop"
install -m755 publish mediamtx "$D/"
install -m644 local.yml "$D/"
install -m644 e11-rtsp.service /etc/systemd/system/
install -d /etc/systemd/system/e11-gc2083.service.d
printf '%s\n' '[Service]' 'ExecStartPost=/bin/sh -c "echo 2 > /sys/module/e11gc/parameters/gain; echo 675 > /sys/module/e11gc/parameters/exposure"' >/etc/systemd/system/e11-gc2083.service.d/light.conf
echo 2 > /sys/module/e11gc/parameters/gain
echo 675 > /sys/module/e11gc/parameters/exposure
systemctl daemon-reload
systemctl start e11-rtsp
sleep 1
systemctl status e11-rtsp --no-pager | head -16
