#!/bin/sh
set -eu
cd /home/admin/e11-camera57
export PATH=$PWD/utils/usr/bin:$PATH LD_LIBRARY_PATH=$PWD/utils/usr/lib/aarch64-linux-gnu
exec >stability.log 2>&1
status(){ echo "$(date +%T) eth=$(cat /sys/class/net/eth0/carrier_changes) temp=$(cat /sys/class/thermal/thermal_zone0/temp) $(grep ^vi /sys/kernel/debug/pm_genpd/pm_genpd_summary)"; }
status
for i in $(seq 1 40);do
 timeout 6 v4l2-ctl --stream-mmap=4 --stream-count=6 --stream-to=/dev/null
 echo "cycle=$i"
 status
 sleep 0.2
done
timeout 145 v4l2-ctl --stream-mmap=4 --stream-count=3600 --stream-to=/dev/null
status
for i in $(seq 1 5);do
 timeout 12 /usr/local/sbin/e11-camera jpg >/dev/null
 echo "jpg=$i"
done
status
echo PASS
