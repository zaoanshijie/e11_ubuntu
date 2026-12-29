#!/bin/bash
set -eu
if systemctl is-active --quiet e11-xiaofei; then systemctl stop e11-xiaofei; fi
f=/run/systemd/system/e11panel-runtime.service.d/81-e11-wake.conf
if test -f "$f"; then
  if ! grep -qx closed /proc/asound/card0/pcm0p/sub0/status || ! grep -qx closed /proc/asound/card1/pcm0c/sub0/status; then
    echo "Wake stopped. Finish recording/playback before retrying rollback."
    exit 1
  fi
  rm -f "$f"
  systemctl daemon-reload
  systemctl try-restart e11panel-runtime
  rm -f /run/e11-wake-audio/arecord /run/e11-wake-audio/aplay
  rmdir /run/e11-wake-audio
fi
