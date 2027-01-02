#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail
base=$(realpath -e "${1:?supply a symbol-enabled E11 base DTB}")
cd "$(dirname "$0")/.."
mkdir -p .work
out=$(mktemp -d "$PWD/.work/camera-dtb.XXXXXXXX")
spi=/spi@fe640000
[[ $(fdtget "$base" "$spi" status) == disabled ]]
[[ -z $(fdtget -l "$base" "$spi") ]]
for name in camera ptz; do
    dtc -@ -I dts -O dtb -o "$out/$name.dtbo" "dts/e11-$name-lab.dtso"
done
dt=$out/camera-ptz.dtb
fdtoverlay -i "$base" -o "$dt" "$out/camera.dtbo" "$out/ptz.dtbo"
for sym in spi3 i2c2 vicap vicap_mmu csi_dphy; do
    node=$(fdtget "$dt" /__symbols__ "$sym")
    [[ $(fdtget "$dt" "$node" status) == okay ]]
done
[[ $(fdtget "$dt" "$spi/motor@0" compatible) == tmi,tmi8150b ]]
[[ $(fdtget "$dt" /e11-camera-test compatible) == e11,camera-test ]]
[[ $(fdtget "$dt" /aliases ethernet0) == /ethernet@fe010000 ]]
echo "$dt"
