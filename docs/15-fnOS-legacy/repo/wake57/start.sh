#!/bin/bash
set -eu
cd /home/admin/e11-wake57
test "$(systemctl show -p User --value e11panel-runtime)" = admin
test "$(sha256sum /vol1/@appcenter/e11panel/server/panel.py | cut -d' ' -f1)" = fdef1073868dc787c46a181030cab35e2313314797261a014d112d29f837f807
test -s reply.wav
test -s audio.conf
drop=/run/systemd/system/e11panel-runtime.service.d
if ! test -e "$drop/81-e11-wake.conf"; then
  grep -qx closed /proc/asound/card0/pcm0p/sub0/status
  grep -qx closed /proc/asound/card1/pcm0c/sub0/status
  mkdir -p "$drop" /run/e11-wake-audio
  for tool in aplay arecord; do
    install -m755 pcm-wrapper /run/e11-wake-audio/$tool
  done
  install -m644 panel.conf "$drop/81-e11-wake.conf"
  systemctl daemon-reload
  systemctl restart e11panel-runtime
  sleep 2
fi
pid=$(systemctl show -p MainPID --value e11panel-runtime)
tr '\0' '\n' </proc/"$pid"/environ | grep '^PATH=/run/e11-wake-audio:'
if [ "${1:-}" = prepare ]; then exit 0; fi
systemd-run --unit=e11-xiaofei --collect -p User=admin -p SupplementaryGroups=audio -p PrivateNetwork=yes -p NoNewPrivileges=yes -p ProtectSystem=strict -p ProtectHome=read-only -p PrivateTmp=yes -p RestrictAddressFamilies=AF_UNIX -p MemoryMax=150M -p Nice=5 -p WorkingDirectory=/home/admin/e11-wake57 /usr/bin/python3 -Bu /home/admin/e11-wake57/wake.py --live
