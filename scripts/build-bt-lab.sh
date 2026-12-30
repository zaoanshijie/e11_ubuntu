#!/usr/bin/env bash
# Build only. Linux GPL-2.0 sources; adapted from Mayank Raut's 2026-12-22 proposal:
# https://lkml.iu.edu/2612.2/16155.html
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
k=$(realpath "${KDIR:-$root/.work/kernel/src}")
export ARCH=arm64 CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
[[ $(make -s -C "$k" kernelrelease) == 6.18.70 ]]
mkdir -p "$root/.work"
d=$(mktemp -d "$root/.work/bt.XXXXXXXX")
echo "$d"
cp "$k"/drivers/bluetooth/{*.c,*.h,Makefile} "$d/"
echo "a06f3f7c81812399dc184245514dfb16c254e75242d3253347df3b819c2a1d7d  $d/btrtl.c" | sha256sum -c -
python3 - "$d/btrtl.c" <<'PY'
import pathlib,sys
p=pathlib.Path(sys.argv[1])
s=p.read_text()
for anchor,addition in [
 ('CHIP_ID_8852B = 20,','CHIP_ID_8822E = 33,'),
 ('/* 8822C with USB interface */','''{ IC_INFO(RTL_ROM_LMP_8822B, 0xe, 0xc, HCI_UART),
          .config_needed = true, .has_rom_version = true, .has_msft_ext = true,
          .fw_name = "rtl_bt/rtl8822es_fw", .cfg_name = "rtl_bt/rtl8822es_config",
          .hw_info = "rtl8822es" },'''),
 ('{ RTL_ROM_LMP_8822B, 13 },','{ RTL_ROM_LMP_8822B, 33 },'),
 ('case CHIP_ID_8822C:', 'case CHIP_ID_8822E:')]:
    if s.count(anchor)!=1: sys.exit('Unexpected btrtl source')
    s=s.replace(anchor,addition+'\n\t'+anchor)
p.write_text(s+'\nMODULE_FIRMWARE("rtl_bt/rtl8822es_fw.bin");\nMODULE_FIRMWARE("rtl_bt/rtl8822es_config.bin");\n')
PY
make -s -j4 -C "$k" M="$d" CONFIG_BT_HCIUART_3WIRE=y CONFIG_BT_HCIUART_RTL=y KCFLAGS='-DCONFIG_BT_HCIUART_3WIRE=1 -DCONFIG_BT_HCIUART_RTL=1' btrtl.ko hci_uart.ko
modinfo -F firmware "$d/btrtl.ko" | grep rtl8822es
modinfo -F alias "$d/hci_uart.ko" | grep rtl8822cs
modinfo -F depends "$d/hci_uart.ko"
sha256sum "$d"/{btrtl,hci_uart}.ko
