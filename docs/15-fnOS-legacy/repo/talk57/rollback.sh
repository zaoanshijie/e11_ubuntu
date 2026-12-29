#!/bin/bash
set -eu
f=/run/systemd/system/e11-xiaofei.service.d/84-talk.conf
if test -f "$f"; then
 rm -f "$f"
 systemctl daemon-reload
 systemctl try-restart e11-xiaofei
fi
for unit in e11-localvoice e11-qwen e11-nasctl; do
 if systemctl is-active --quiet "$unit"; then systemctl stop "$unit"; fi
done
