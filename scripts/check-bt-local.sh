#!/usr/bin/env bash
set -euo pipefail
kernel=$(realpath "$2")
cd "$1"
[[ $(cat "$kernel/kernel-version.txt") == 6.18.70 ]]
sha256sum config base.dtb Image rk3566-e11.dtb hci_uart.ko btrtl.ko rtl_bt/rtl8822es_{fw,config}.bin | cmp - SHA256SUMS
cmp config "$kernel/config"
cmp base.dtb "$kernel/rk3566-e11.dtb"
for name in btrtl hci_uart; do
    magic=$(modinfo -F vermagic "$name.ko")
    [[ $magic == '6.18.70 '* && $magic == "$(modinfo -F vermagic "$kernel/modules/lib/modules/6.18.70/kernel/drivers/bluetooth/$name.ko")" ]]
done
[[ $(fdtget rk3566-e11.dtb /serial@fe650000/bluetooth compatible) == 'realtek,rtl8822es-bt realtek,rtl8822cs-bt' ]]
