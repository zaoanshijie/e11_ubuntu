#!/bin/bash
set -eu
cd /home/admin/e11-talk57
if ! systemctl is-active --quiet e11-xiaofei; then bash ../e11-wake57/start.sh; fi
bash prepare.sh
bash activate.sh || { bash rollback.sh; exit 1; }
