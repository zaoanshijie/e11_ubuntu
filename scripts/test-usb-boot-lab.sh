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
usb=$(readlink -e /sys/block/sda/device)
while [[ $usb == /sys/* && ! -r $usb/idVendor ]]; do
    usb=${usb%/*}
done
[[ -r $usb/speed ]]
speed=$(cat "$usb/speed")
echo "usb=${usb##*/} link_Mbps=$speed bytes=$size ioerr_before=$before"
if [[ ${REQUIRE_USB3:-0} == 1 && $speed -lt 5000 ]]; then
    echo 'SuperSpeed not negotiated' >&2
    exit 2
fi
for pass in 1 2 3; do
    start=$(date +%s%N)
    digest=$(dd if="$boot" bs=1M iflag=direct status=none | sha256sum)
    elapsed=$(( $(date +%s%N) - start ))
    (( elapsed > 0 ))
    rate=$(( size * 10000 / elapsed ))
    after=$(cat "$err")
    echo "pass=$pass read_hash_MBps=$((rate/10)).$((rate%10)) ioerr=$after sha256=${digest%% *}"
    [[ $(cat "$usb/speed") == "$speed" ]]
    [[ $before == "$after" && ${first:-$digest} == "$digest" ]]
    first=$digest
done
