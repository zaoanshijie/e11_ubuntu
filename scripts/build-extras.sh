#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Build development modules outside the autoload tree.
set -euo pipefail
cd "$(dirname "$0")/.."
stage=$(realpath "$1")
dest=$stage/lab
mkdir "$dest"
work=$(mktemp -d "$PWD/.work/extras.XXXXXXXX")
export ARCH=arm64 CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
cp drivers/panel/*.c drivers/audio/acm8623.c "$work/"
printf '%s\n' 'obj-m := e11_panel.o e11_backlight.o acm8623.o' > "$work/Makefile"
make -s -C "$KDIR" M="$work" modules
cp "$work"/*.ko "$dest/"
tr -d '\r' < docs/15-fnOS-legacy/repo/firmware/camera57/regs.h > "$work/regs.h"
GC_REGS="$work/regs.h" bash scripts/build-camera-lab.sh | tee "$work/cam.log"
cam=$(sed -n '\|^/.*/\.work/camera\.[[:alnum:]]*$|p' "$work/cam.log")
cp "$cam"/*.ko "$dest/"
dt=$(bash scripts/build-camera-dtb-lab.sh "$stage/rk3566-e11.dtb")
cp "$dt" "$dest/"
bash scripts/build-bt-lab.sh | tee "$work/bt.log"
read -r bt < "$work/bt.log"
cp "$bt"/{btrtl,hci_uart}.ko "$dest/"
dtc -@ -I dts -O dtb -o "$work/bt.dtbo" dts/e11-bt-lab.dtso
fdtoverlay -i "$dt" -o "$dest/camera-ptz-bt.dtb" "$work/bt.dtbo"
for m in e11_panel e11_backlight acm8623 e11gc e11_pan phy-rockchip-inno-csidphy btrtl hci_uart; do
    [[ $(modinfo -F vermagic "$dest/$m.ko") == '6.18.70 '*aarch64* ]]
done
(cd "$dest" && sha256sum *.dtb *.ko > SHA256SUMS)
