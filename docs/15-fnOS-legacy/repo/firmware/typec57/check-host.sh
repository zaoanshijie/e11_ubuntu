#!/bin/bash
# Read-only observation. No disk mount, power switching, or HID input capture.
set -u
echo "=== $(date -Iseconds) ==="
printf 'DWC3: '; tr -d '\0' </proc/device-tree/usb@fcc00000/dr_mode; echo
for f in data_role power_role power_operation_mode orientation; do
 if test -r "/sys/class/typec/port0/$f"; then echo "$f: $(cat /sys/class/typec/port0/$f)"; fi
done
grep 0-004e /proc/interrupts || :
grep -A1 vcc5v0_usb_otg /sys/kernel/debug/regulator/regulator_summary || :
for dev in /sys/bus/usb/devices/*; do
 case "$(readlink -f "$dev")" in
 */fcc00000.usb/*) echo "$(basename "$dev") $(cat "$dev/product" 2>/dev/null) $(basename "$(readlink "$dev/driver")")";;
 esac
done
lsusb -t
lsblk -o NAME,TYPE,TRAN,SIZE,FSTYPE,MOUNTPOINTS | grep -E 'usb|sd[a-z]' || :
echo "eth0 link transitions: $(cat /sys/class/net/eth0/carrier_changes)"
uptime
