#!/usr/bin/env bash
# Pinned Wi-Fi build for a prepared E11 kernel and an empty module destination.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
repo=$(realpath "${E11_WIFI_REPO:?Set E11_WIFI_REPO to a local rtl8822cs-driver Git checkout}")
kdir=$(realpath "$1")
dest=$2
rev=73e2a48b7632eeb9a78195d328e1fae39d9fc8ef
export ARCH=arm64 CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
[[ -s $kdir/Module.symvers && $(cat "$kdir/include/config/kernel.release") == 6.18.70 ]]
[[ ! -e $dest && ! -L $dest ]] || { echo 'Refusing to replace existing module' >&2; exit 2; }
[[ $(git -C "$repo" rev-parse "$rev:rtl8822cs") == 6eae4b2352f2a1417a83a7822b620346c75ee982 ]]
mkdir -p "$root/.work"
tmp=$(mktemp -d "$root/.work/wifi.XXXXXXXX")
echo "Wi-Fi build directory: $tmp"
m=$tmp/rtl8822es
mkdir "$m"
git -C "$repo" archive "$rev" rtl8822cs | tar -xf - --strip-components=1 -C "$m"
python3 -I "$root/drivers/wifi/prepare-618.py" "$m"
make -s -C "$kdir" M="$m" clean
make -s -C "$kdir" M="$m" -j"${JOBS:-4}" modules
ko=$m/88x2es.ko
[[ $(modinfo -F alias "$ko") == 'sdio:c07v024CdA822*' ]]
[[ $(modinfo -F vermagic "$ko") == '6.18.70 '*aarch64* ]]
[[ $(modinfo -F license "$ko") == GPL ]]
install -Dm644 "$ko" "$dest"
sha256sum "$dest"
