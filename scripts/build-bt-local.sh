#!/usr/bin/env bash
# Produce a private supplement, never embed vendor blobs in a public kernel tar.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
: "${KERNEL_SRC:?use a dedicated configured 6.18.70 build tree}"
: "${E11_BT_VENDOR:?path to extracted vendor/firmware}"
: "${E11_BT_LOCAL:?fresh private output directory outside public out}"
k=$(realpath "$KERNEL_SRC")
base=${OUT:-$root/out}/rk3566-e11.dtb
export ARCH=arm64 CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
[[ -s $k/Module.symvers && -s $base && $(make -s -C "$k" kernelrelease) == 6.18.70 ]]
[[ $(fdtget "$base" / compatible) == 'chinaunicom,aiunibox-e11 rockchip,rk3566' ]]
[[ $(realpath -m "$E11_BT_LOCAL")/ != "$(realpath -m "${OUT:-$root/out}")/"* ]]
python3 -I "$root/tools/e11_bt_stage.py" "$E11_BT_VENDOR" "$E11_BT_LOCAL"
d=$(realpath "$E11_BT_LOCAL")
patchfile=$root/scripts/e11-bt-pio.patch
if patch -d "$k" --batch --forward --fuzz=0 -p1 --dry-run < "$patchfile"; then
    patch -d "$k" --batch --forward --fuzz=0 -p1 < "$patchfile"
else
    patch -d "$k" --batch --force --reverse --fuzz=0 -p1 --dry-run < "$patchfile"
fi
make -C "$k" -j4 Image
cp "$k/arch/arm64/boot/Image" "$d/Image"
cp "$k/.config" "$d/config"
cp "$base" "$d/base.dtb"
dtc -@ -I dts -O dtb -o "$d/bt.dtbo" "$root/dts/e11-bt-lab.dtso"
fdtoverlay -i "$base" -o "$d/rk3566-e11.dtb" "$d/bt.dtbo"
KDIR="$k" bash "$root/scripts/build-bt-lab.sh" | tee "$d/modules.log"
read -r modules < "$d/modules.log"
for m in hci_uart btrtl; do
    [[ $(modinfo -F vermagic "$modules/$m.ko") == "$(modinfo -F vermagic "$k/drivers/bluetooth/$m.ko")" ]]
    cp "$modules/$m.ko" "$d/"
done
(cd "$d" && sha256sum config base.dtb Image rk3566-e11.dtb hci_uart.ko btrtl.ko rtl_bt/rtl8822es_{fw,config}.bin > SHA256SUMS && sha256sum -c SHA256SUMS)
