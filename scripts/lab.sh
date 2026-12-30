#!/usr/bin/env bash
# Local development entry point. No device access.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export E11_CACHE=${E11_CACHE:-/mnt/data/env/e11}
unset WORK OUT KERNEL_SRC
mkdir -p .work out
exec 9>.work/lab.lock
flock -n 9 || { echo 'another lab build is running' >&2; exit 1; }
if [[ -n ${E11_PROXY:-} ]]; then export http_proxy=$E11_PROXY https_proxy=$E11_PROXY; fi
uboot(){
    bash uboot/build-uboot.sh
    if [[ ${E11_DEBUG_BOOT:-usb} == emmc ]]; then
        python3 tools/dev/test-fit.py .work/debug-fit/u-boot-emmc.itb
    else
        python3 tools/dev/test-fit.py out/u-boot.itb
    fi
}
check_dtb(){
    test -s out/rk3566-e11.dtb
    fdtget -ts out/rk3566-e11.dtb / compatible | grep -qw 'chinaunicom,aiunibox-e11'
    if dtc -q -I dtb -O dts out/rk3566-e11.dtb | grep 'mode-e11-emmc'; then
        echo 'Experimental reboot marker not allowed' >&2; exit 1
    fi
}
kernel(){ bash scripts/build-kernel.sh full; check_dtb; }
image(){
    check_dtb
    shopt -s nullglob
    local k=(out/e11-kernel-*.tar.zst)
    [[ ${#k[@]} -eq 1 ]] || { echo 'expected exactly one kernel archive' >&2; exit 1; }
    tar --zstd -xOf "${k[0]}" ./rk3566-e11.dtb | cmp - out/rk3566-e11.dtb || { echo 'Rebuild kernel archive before image' >&2; exit 1; }
    bash scripts/build-image.sh
}
if [[ ${E11_DEBUG_BOOT:-usb} != usb && ${1:-} != uboot ]]; then
    echo 'E11_DEBUG_BOOT is only available for uboot' >&2; exit 2
fi
case ${1:-} in
    full) uboot; kernel; bash scripts/build-rootfs.sh; image ;;
    uboot) uboot ;;
    dtb) bash scripts/build-kernel.sh dtb; check_dtb ;;
    kernel) kernel ;;
    rootfs) bash scripts/build-rootfs.sh ;;
    image) image ;;
    *) echo 'usage: bash scripts/lab.sh full|uboot|dtb|kernel|rootfs|image' >&2; exit 2 ;;
esac
