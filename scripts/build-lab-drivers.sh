#!/usr/bin/env bash
# Build-only. No installation, firmware downloads or changes to boot media.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
kdir=$(realpath "${KDIR:-$root/.work/kernel/src}")
if [[ ${AUDIO_ONLY:-0} != 1 ]]; then
    : "${WIFI_SRC:?Point WIFI_SRC at clean Cohen0415/rtl8822cs-driver 73e2a48b7632eeb9a78195d328e1fae39d9fc8ef/rtl8822cs}"
fi
export ARCH=arm64 CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
[[ $(make -s -C "$kdir" kernelrelease) == 6.18.70 ]] || { echo 'Expected E11 6.18.70' >&2; exit 2; }
mkdir -p "$root/.work"
work=$(mktemp -d "$root/.work/drivers.XXXXXXXX")
echo "Build directory: $work"
mkdir "$work/camera" "$work/audio"
cp "$root/drivers/audio/acm8623.c" "$work/audio/"
printf '%s\n' 'obj-m := acm8623.o' > "$work/audio/Makefile"
make -s -C "$kdir" M="$work/audio" modules
[[ $(modinfo -F vermagic "$work/audio/acm8623.ko") == '6.18.70 '*aarch64* ]]
sha256sum "$work/audio/acm8623.ko"
if [[ ${AUDIO_ONLY:-0} == 1 ]]; then exit 0; fi
cp "$root/drivers/camera/e11gc.c" "$work/camera/"
tr -d '\r' < "$root/docs/15-fnOS-legacy/repo/firmware/camera57/regs.h" > "$work/camera/regs.h"
echo "01ce4a2e6f7ddab8feb524d9ba0b50009e864d2c831da9c6092feea85494153f  $work/camera/regs.h" | sha256sum -c -
printf '%s\n' 'obj-m := e11gc.o' > "$work/camera/Makefile"
make -s -C "$kdir" M="$work/camera" modules
cp -a "$(realpath "$WIFI_SRC")" "$work/rtl8822es"
python3 -I "$root/drivers/wifi/prepare-618.py" "$work/rtl8822es"
make -s -C "$kdir" M="$work/rtl8822es" clean
make -s -j"${JOBS:-4}" -C "$kdir" M="$work/rtl8822es" modules
[[ $(modinfo -F alias "$work/rtl8822es/88x2es.ko") == 'sdio:c07v024CdA822*' ]]
for module in "$work/camera/e11gc.ko" "$work/rtl8822es/88x2es.ko"; do
    [[ $(modinfo -F vermagic "$module") == '6.18.70 '*aarch64* ]]
    sha256sum "$module"
done
