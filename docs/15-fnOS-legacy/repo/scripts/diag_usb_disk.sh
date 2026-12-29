#!/bin/sh
# USB 外接盘掉线诊断。全只读操作，不碰数据。root 运行
#
# 什么时候用：
#   - 目录突然 Input/output error
#   - mount 里出现 emergency_ro
#   - ext4 报 aborted journal / Remounting filesystem read-only
#
# 在这台 E11 上踩过：119G 的卷是 USB 外接的 128G 盘，反复 USB disconnect，
# RAID 还挂在消失的旧 sda 上，于是整个卷只读。数据没丢，盘也没坏。

echo "=== 1. 挂载状态（找 emergency_ro / ro）"
mount | grep -E ' /vol| / ' | sed 's/^/  /'
echo "  --- 只读挂载:"
mount | grep -E 'emergency_ro|\bro\b' | sed 's/^/    /' || echo "    (没有)"

echo
echo "=== 2. USB 掉线记录"
dmesg -T 2>/dev/null | grep -iE 'usb.*disconnect|usb.*reset' | tail -10 | sed 's/^/  /' || echo "  (没有掉线记录)"

echo
echo "=== 3. 块设备错误"
dmesg -T 2>/dev/null | grep -iE 'i/o error|device offline|remounting filesystem read-only|aborted journal' | head -10 | sed 's/^/  /'

echo
echo "=== 4. 盘改名了吗（sda 掉了又识别成 sdb，RAID 还挂在旧名字上）"
dmesg -T 2>/dev/null | grep -iE '\[sd[a-z]\].*logical blocks|Attached SCSI disk' | tail -6 | sed 's/^/  /'

echo
echo "=== 5. 物理设备与拓扑"
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,MODEL,TRAN 2>/dev/null | sed 's/^/  /'
echo "  --- device mapper 底层:"
for d in /sys/block/dm-*/slaves; do
  [ -d "$d" ] && echo "    $(dirname $d | xargs basename) -> $(ls $d 2>/dev/null | tr '\n' ' ')"
done

echo
echo "=== 6. 现在盘还在不在"
ls /sys/block/ | grep -E '^sd|^nvme' | sed 's/^/  在线: /' || echo "  ✗ 没有 USB/SATA 盘在线（完全掉线）"
for v in /vol1 /vol2 /vol3; do
  [ -d "$v" ] || continue
  if ls "$v/" >/dev/null 2>&1; then
    echo "  ✓ $v 可读"
  else
    echo "  ✗ $v 读不了"
  fi
done

echo
echo "=== 7. 建议"
echo "  1. 掉线就把 USB 盘拔下来重插 / 换口，有外接供电一定接上"
echo "  2. E11 的 USB 口供电弱，带 SSD/机械盘容易欠压；NPU/CPU 满载时更容易掉"
echo "  3. 盘恢复后如果卷还挂着旧设备名，可能需要在飞牛存储管理里重新激活，或重启"
echo "  4. 别急着 fsck / remount rw，先确认数据能读、先备份"
echo "  5. 应用运行时（AI 引擎等）尽量装内置 eMMC 的卷，别装 USB 盘上"
