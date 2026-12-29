#!/bin/bash
set -eu
cd /home/admin/e11-talk57
test "$(sha256sum ../e11-wake57/wake.py | cut -d' ' -f1)" = a723c47a02f2d77e50181392689d08269707750891af40c3e4c0d53604f975b5
systemctl is-active --quiet e11-xiaofei
test -S /run/e11-localvoice/notify
test -S /run/e11-qwen/api
d=/run/systemd/system/e11-xiaofei.service.d
mkdir -p "$d"
cat >"$d/84-talk.conf" <<'UNIT'
[Service]
ExecStart=
ExecStart=/usr/bin/python3 -Bu /home/admin/e11-talk57/wakeup.py --live
InaccessiblePaths=/home/admin/e11-talk57/cfg
UNIT
systemctl daemon-reload
systemctl restart e11-xiaofei
sleep 10
systemctl is-active --quiet e11-xiaofei
systemctl show e11-xiaofei -p ExecStart | grep 'e11-talk57/wakeup.py' >/dev/null
