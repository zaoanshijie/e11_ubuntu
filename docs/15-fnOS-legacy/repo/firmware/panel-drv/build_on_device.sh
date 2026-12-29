#!/bin/sh
# build_on_device.sh —— 在设备上就地重编两个内核模块
#
# 用途：飞牛更新换了内核版本后，补丁包里预编译的 .ko 会因 vermagic
#       不匹配而 insmod 失败。设备上有内核头文件
#       (/lib/modules/$(uname -r)/build)，所以可以直接重编。
#
# 用法：
#   sudo sh src/build_on_device.sh
#
# 产物会直接装到 /lib/modules/$(uname -r)/extra/ 并 depmod。

set -u

HERE=$(cd "$(dirname "$0")" && pwd)
K=$(uname -r)
KDIR="/lib/modules/$K/build"
EXTRA="/lib/modules/$K/extra"
WORK=/tmp/e11-build

echo "=== 内核版本: $K"
echo "=== 头文件:   $KDIR"

if [ ! -d "$KDIR" ]; then
	echo "!! 找不到内核头文件 $KDIR"
	echo "   飞牛可能没装 headers，无法在设备上重编。"
	echo "   请把 src/ 里的 .c 发给维护者重新编译。"
	exit 1
fi

for tool in make gcc; do
	command -v "$tool" >/dev/null 2>&1 || {
		echo "!! 缺少 $tool，无法编译"
		exit 1
	}
done

rm -rf "$WORK"
mkdir -p "$WORK"
cp "$HERE/e11_panel.c" "$HERE/e11_backlight.c" "$WORK/"

cat > "$WORK/Makefile" <<'EOF'
obj-m += e11_panel.o
obj-m += e11_backlight.o
KDIR := /lib/modules/$(shell uname -r)/build
PWD  := $(shell pwd)

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules
EOF

echo "=== 编译中"
if ! make -C "$WORK" 2>&1 | tail -20; then
	echo "!! 编译失败"
	exit 1
fi

for m in e11_panel e11_backlight; do
	if [ ! -f "$WORK/$m.ko" ]; then
		echo "!! 没生成 $m.ko"
		exit 1
	fi
done

echo "=== 安装到 $EXTRA"
mkdir -p "$EXTRA"
cp "$WORK/e11_panel.ko" "$WORK/e11_backlight.ko" "$EXTRA/"
depmod -a 2>/dev/null

echo "=== 校验 vermagic"
for m in e11_panel e11_backlight; do
	modinfo "$EXTRA/$m.ko" 2>/dev/null | grep '^vermagic'
done

rm -rf "$WORK"
echo "=== 完成，重启后生效"
