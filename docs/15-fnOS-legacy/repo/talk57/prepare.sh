#!/bin/bash
set -eu
cd /home/admin/e11-talk57
test "$(uname -r)" = 6.18.18.c1202-trim
systemctl is-active --quiet e11-xiaofei
test -f /run/systemd/system/e11panel-runtime.service.d/81-e11-wake.conf
runuser -u admin -- /usr/bin/python3 -I -c 'import json; assert json.load(open("cfg/api.json",encoding="utf-8-sig")).get("api_key"),"API key required"'
if ! systemctl is-active --quiet e11-nasctl; then
systemd-run --unit=e11-nasctl --collect -p User=admin -p RuntimeDirectory=e11-nasctl -p RuntimeDirectoryMode=0700 -p UMask=0077 -p NoNewPrivileges=yes -p ProtectSystem=strict -p ProtectHome=read-only -p InaccessiblePaths=/home/admin/e11-talk57/cfg -p PrivateTmp=yes -p IPAddressDeny=any -p IPAddressAllow=127.0.0.1/8 -p IPAddressAllow=::1/128 -p RestrictAddressFamilies="AF_UNIX AF_INET AF_INET6" -p MemoryMax=45M -p LimitCORE=0 -p WorkingDirectory=/home/admin/e11-talk57 /usr/bin/python3 -Bu /home/admin/e11-talk57/nasctl.py
fi
if ! systemctl is-active --quiet e11-localvoice; then
systemd-run --unit=e11-localvoice --collect -p User=admin -p SupplementaryGroups=audio -p RuntimeDirectory=e11-localvoice -p RuntimeDirectoryMode=0700 -p UMask=0077 -p PrivateNetwork=yes -p NoNewPrivileges=yes -p ProtectSystem=strict -p ProtectHome=read-only -p InaccessiblePaths=/home/admin/e11-talk57/cfg -p PrivateTmp=yes -p RestrictAddressFamilies=AF_UNIX -p MemoryMax=395M -p MemorySwapMax=32M -p LimitCORE=0 -p Nice=6 -p WorkingDirectory=/home/admin/e11-talk57 /usr/bin/python3 -Bu /home/admin/e11-talk57/talk.py --live
fi
if ! systemctl is-active --quiet e11-qwen; then
systemd-run --unit=e11-qwen --collect -p User=admin -p PrivateDevices=yes -p NoNewPrivileges=yes -p RuntimeDirectory=e11-qwen -p RuntimeDirectoryMode=0700 -p UMask=0077 -p ProtectSystem=strict -p ProtectHome=read-only -p PrivateTmp=yes -p MemoryMax=75M -p LimitCORE=0 -p WorkingDirectory=/home/admin/e11-talk57 /usr/bin/python3 -Bu /home/admin/e11-talk57/bridge.py
fi
for i in {1..100}; do
  if test -S /run/e11-nasctl/sock && test -S /run/e11-qwen/api && test -S /run/e11-localvoice/notify; then
    echo 'Relay and voice services ready'
    exit 0
  fi
  sleep 1
done
echo 'Preparation failed'
exit 1
