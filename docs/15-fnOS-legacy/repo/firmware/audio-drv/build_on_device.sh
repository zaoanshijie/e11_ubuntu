#!/bin/sh
# =====================================================================
#  在设备上重新编译 acm8623.ko（内核升级后必须重编）
#
#  用法:
#    1. 把 src/ 传到设备:   scp -r src/ admin@<IP>:/tmp/audio-src/
#    2. 设备上跑:           sudo sh /tmp/audio-src/build_on_device.sh
#
#  前提: 设备上要有内核头文件 /lib/modules/$(uname -r)/build
#        （飞牛 fnOS 自带，没有的话装 kernel-devel 之类的包）
# =====================================================================
set -u

SRCDIR=$(cd "$(dirname "$0")" && pwd)
KVER=$(uname -r)
KDIR=/lib/modules/$KVER/build
OUT=$SRCDIR

echo "======================================================="
echo "  重新编译 acm8623.ko"
echo "======================================================="
echo "  内核: $KVER"
echo "  源码: $SRCDIR"

[ "$(id -u)" = 0 ] || { echo "  ✗ 需要 root: sudo sh $0" >&2; exit 1; }

echo
echo "=== 1. 检查内核头文件"
if [ -d "$KDIR" ]; then
  echo "  ✓ $KDIR"
else
  echo "  ✗ 没有 $KDIR"
  echo "    飞牛 fnOS 一般自带。没有的话先装内核头文件包。"
  exit 1
fi

echo
echo "=== 2. 编译"
cd "$SRCDIR" || exit 1
make -C "$KDIR" M="$SRCDIR" ARCH=arm64 modules > /tmp/acm8623_build.log 2>&1
rc=$?
echo "  退出码: $rc"
if [ $rc -ne 0 ]; then
  echo "  ✗ 编译失败，日志尾部:"
  tail -30 /tmp/acm8623_build.log | sed 's/^/      /'
  exit 1
fi
grep -E 'warning:' /tmp/acm8623_build.log | head -5 | sed 's/^/    /'

[ -f "$OUT/acm8623.ko" ] || { echo "  ✗ 没生成 acm8623.ko"; exit 1; }
echo "  ✓ $OUT/acm8623.ko  $(stat -c %s "$OUT/acm8623.ko") B"

echo
echo "=== 3. 验证符号"
if command -v nm >/dev/null 2>&1; then
  echo "  --- 控件:"
  strings "$OUT/acm8623.ko" 2>/dev/null | grep -E 'Playback Volume' | sed 's/^/    /'
fi

echo
echo "=== 4. 装到 extra/ + depmod"
MODDIR=/lib/modules/$KVER/extra
mkdir -p "$MODDIR" /usr/local/lib/e11-audio
install -m 0644 "$OUT/acm8623.ko" "$MODDIR/acm8623.ko"
install -m 0644 "$OUT/acm8623.ko" /usr/local/lib/e11-audio/acm8623.ko
depmod -a
echo "  ✓ 已安装并 depmod"

echo
echo "=== 5. 重载"
systemctl stop e11-audio.service 2>/dev/null || true
rmmod acm8623 2>/dev/null || true
sleep 2
systemctl start e11-audio.service 2>/dev/null || modprobe acm8623
sleep 3
if lsmod | grep -q '^acm8623'; then
  echo "  ✓ acm8623 已加载"
  dmesg | grep -i acm8623 | tail -5 | sed 's/^/    /'
else
  echo "  ✗ 加载失败"
  dmesg | grep -iE 'acm8623|invalid|version' | tail -10 | sed 's/^/    /'
  exit 1
fi

echo
echo "=== 6. 声卡"
aplay -l 2>/dev/null | grep 'card 0' | sed 's/^/  /' || echo "  ✗ 没有声卡"

echo
echo "  完成。把 $OUT/acm8623.ko 拉回本地替换 files/ 里的："
echo "    scp admin@<IP>:$OUT/acm8623.ko files/acm8623.ko"
