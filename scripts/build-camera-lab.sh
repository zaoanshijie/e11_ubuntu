#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Build only; supply the GC2083 register table separately.
set -euo pipefail
cd "$(dirname "$0")/.."
k=$(realpath "${KDIR:-.work/kernel/src}")
regs=${GC_REGS:-.work/gc-ref/regs.h}
phy=phy-rockchip-inno-csidphy
mkdir -p .work
d=$(mktemp -d "$PWD/.work/camera.XXXXXXXX")
cp "$regs" "$d/regs.h"
cp drivers/camera/e11gc.c "$d/"
cp drivers/camera/e11_pan.c "$d/"
cp "$k/drivers/phy/rockchip/$phy.c" "$d/"
cd "$d"
sha256sum -c <<EOF
e544d7cb24c89a9d16a60229b4f30282204dc3e932a8f64fba6e53598e30d9bf  $phy.c
01ce4a2e6f7ddab8feb524d9ba0b50009e864d2c831da9c6092feea85494153f  regs.h
EOF
# phy_create inherits runtime PM only if its parent has PM enabled already.
python3 - "$phy.c" <<'PY'
import pathlib,sys
p=pathlib.Path(sys.argv[1]); s=p.read_text()
s=s.replace('\tphy = devm_phy_create(', '''\tret = devm_pm_runtime_enable(dev);
\tif (ret)
\t\treturn ret;

\tphy = devm_phy_create(''')
s=s.replace('\tpm_runtime_enable(dev);\n\n','')
s=s[:s.index('static void rockchip_inno_csidphy_remove')] + s[s.index('static struct platform_driver rockchip_inno_csidphy_driver'):]
s=s.replace('\t.remove = rockchip_inno_csidphy_remove,\n','')
p.write_text(s)
PY
printf 'obj-m := %s.o e11gc.o e11_pan.o\n' "$phy" > Makefile
make -s -C "$k" ARCH=arm64 CROSS_COMPILE="${CROSS_COMPILE-aarch64-linux-gnu-}" M="$d" modules
printf '%s\n' "$d"
sha256sum *.ko
