#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Read the unmounted boot partition only. Never hash a changing rootfs.
set -euo pipefail
root=$(findmnt -no SOURCE /)
[[ $root == /dev/sda2 && $(lsblk -dnro TRAN /dev/sda) == usb ]]
boot=/dev/sda1
[[ -b $boot && -z $(lsblk -nro MOUNTPOINTS "$boot") ]]
size=$(blockdev --getsize64 "$boot")
(( size > 0 && size <= 1024*1024*1024 ))
err=/sys/block/sda/device/ioerr_cnt
before=$(cat "$err")
echo "bytes=$size ioerr_before=$before"
for pass in 1 2 3; do
    digest=$(dd if="$boot" bs=1M iflag=direct status=none | sha256sum)
    after=$(cat "$err")
    echo "pass=$pass ioerr=$after sha256=${digest%% *}"
    [[ $before == "$after" && ${first:-$digest} == "$digest" ]]
    first=$digest
done
