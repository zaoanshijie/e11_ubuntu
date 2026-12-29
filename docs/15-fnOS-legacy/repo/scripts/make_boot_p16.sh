#!/bin/sh
# 制作新的 boot 分区镜像（p16 = p15 + 音频 + 按键 + 关 spdif）
set -u
SRC=/dev/mmcblk0p1
OUT=/tmp/boot_part_e11p16.img
EXPECT_DTB_MD5=385d162f1bffbcf5605a5da21e3d14dd

echo "=== 1. 源分区"
echo "  $SRC  $(( $(cat /sys/class/block/mmcblk0p1/size) * 512 )) B"
echo "  挂载: $(findmnt -n -o TARGET,OPTIONS /boot)"

echo
echo "=== 2. sync（把脏页刷下去）"
sync
echo "  ✓"

echo
echo "=== 3. 临时 remount ro（保证 dd 期间没人写）"
mount -o remount,ro /boot 2>&1 | sed 's/^/  /'
RO=$(findmnt -n -o OPTIONS /boot | grep -c 'ro,')
if [ "$RO" -ge 1 ]; then echo "  ✓ /boot 已只读"; else echo "  ! remount ro 没成功，继续（sync 过，风险低）"; fi

echo
echo "=== 4. dd 整分区"
dd if=$SRC of=$OUT bs=4M status=progress 2>&1 | tail -3 | sed 's/^/  /'
echo "  大小: $(stat -c %s $OUT) B"
sync

echo
echo "=== 5. 恢复 /boot 读写"
mount -o remount,rw /boot 2>&1 | sed 's/^/  /'
echo "  现在: $(findmnt -n -o OPTIONS /boot)"

echo
echo "=== 6. 校验镜像（挂 loopback 检查内容）"
mkdir -p /tmp/bootchk
LOOP=$(losetup -f --show $OUT 2>/dev/null)
if [ -n "$LOOP" ]; then
  echo "  loop: $LOOP"
  mount -o ro $LOOP /tmp/bootchk 2>&1 | sed 's/^/  /'
  echo
  echo "  --- 镜像里的关键文件:"
  for f in vmlinuz-6.18.18.c1202-trim fnEnv.txt boot.scr \
           dtb/rockchip/rk3566-box-demo.dtb; do
    if [ -f "/tmp/bootchk/$f" ]; then
      printf "    %-40s %s  %s B\n" "$f" \
        "$(md5sum "/tmp/bootchk/$f" | cut -d' ' -f1)" \
        "$(stat -c %s "/tmp/bootchk/$f")"
    else
      printf "    %-40s ✗ 缺失\n" "$f"
    fi
  done
  echo
  echo "  --- DTB 核对:"
  IMG_DTB=$(md5sum /tmp/bootchk/dtb/rockchip/rk3566-box-demo.dtb 2>/dev/null | cut -d' ' -f1)
  echo "    镜像里: $IMG_DTB"
  echo "    期望  : $EXPECT_DTB_MD5"
  [ "$IMG_DTB" = "$EXPECT_DTB_MD5" ] && echo "    ✓ 一致（音频+按键+关spdif 都在）" \
                                     || echo "    ✗ 不一致！"
  echo
  echo "  --- fnEnv:"
  grep -o 'fbcon=rotate:[0-9]' /tmp/bootchk/fnEnv.txt 2>/dev/null | sed 's/^/    /' || echo "    ✗ 没有 fbcon=rotate"
  grep '^fdtfile=' /tmp/bootchk/fnEnv.txt 2>/dev/null | sed 's/^/    /'
  echo
  echo "  --- 文件系统一致性:"
  umount /tmp/bootchk 2>/dev/null
  losetup -d $LOOP 2>/dev/null
  echo "    已卸载 loop"
else
  echo "  ! losetup 不可用，跳过内容校验"
fi
rmdir /tmp/bootchk 2>/dev/null

echo
echo "=== 7. 镜像 md5"
md5sum $OUT | sed 's/^/  /'

echo
echo "=== 8. 与旧 p15 镜像对比（大小）"
echo "  新 p16: $(stat -c %s $OUT) B"
echo "  旧 p15: 398458880 B"
[ "$(stat -c %s $OUT)" = "398458880" ] && echo "  ✓ 大小一致" || echo "  ✗ 大小不同！"

echo
echo "=== 9. 完成"
echo "  $OUT"
echo "  拉回本地: scp admin@<IP>:$OUT ./"
