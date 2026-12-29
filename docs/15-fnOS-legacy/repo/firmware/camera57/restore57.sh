#!/bin/sh
set -eu
cd /home/admin/e11-camera57
cmp env.vi /boot/fnEnv.txt
cmp backup-prebus/fnEnv.txt /boot/fnEnv.txt.prebus57
cmp base.dtb /boot/dtb/rockchip/rk3566-box-demo.dtb
echo "a7722942ac698b053b18c6282f21a101c53eed374714919b559d990eac1fba22  /boot/fnEnv.txt.prebus57" | sha256sum -c -
systemctl disable e11-gc2083.service
cp -p /boot/fnEnv.txt.prebus57 /boot/fnEnv.restore57
mv /boot/fnEnv.restore57 /boot/fnEnv.txt
sync
echo "Boot selection restored. Reboot to finish."
