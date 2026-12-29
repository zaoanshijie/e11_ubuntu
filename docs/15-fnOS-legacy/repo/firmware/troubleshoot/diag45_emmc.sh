#!/bin/sh
echo "=== 1. 坏的是哪个文件（inode 91520）"
echo "  --- 用 find 定位:"
find / -xdev -inum 91520 2>/dev/null | head -5 | sed 's/^/    /'
echo "  --- btrfs 直接查 inode:"
btrfs inspect-internal dump-inode /dev/mmcblk0p2 91520 2>/dev/null | head -10 | sed 's/^/    /' || echo "    (命令不可用)"

echo
echo "=== 2. eMMC 硬件错误（关键判断）"
dmesg 2>/dev/null | grep -icE 'mmc0: error|mmcblk0: error|mmc0: timeout' | sed 's/^/  mmc 错误数: /'
dmesg 2>/dev/null | grep -iE 'mmc0: error|mmcblk0: error|mmc0: timeout|card.*error' | tail -10 | sed 's/^/  /'
echo "  --- eMMC 寿命（如果有 ext_csd）:"
cat /sys/block/mmcblk0/device/life_time 2>/dev/null | sed 's/^/    life_time: /'
cat /sys/block/mmcblk0/device/pre_eol_info 2>/dev/null | sed 's/^/    pre_eol_info: /'
cat /sys/block/mmcblk0/device/manfid 2>/dev/null | sed 's/^/    manfid: /'

echo
echo "=== 3. btrfs 设备统计"
btrfs device stats / 2>/dev/null | sed 's/^/  /' || echo "  (命令失败)"

echo
echo "=== 4. btrfs scrub 状态"
btrfs scrub status / 2>/dev/null | head -8 | sed 's/^/  /' || echo "  (未运行过)"

echo
echo "=== 5. 文件系统状态"
btrfs filesystem usage / 2>/dev/null | head -10 | sed 's/^/  /' || echo "  (命令失败)"

echo
echo "=== 6. 错误还在增长吗（看 corrupt 计数）"
dmesg 2>/dev/null | grep -oE 'corrupt [0-9]+' | tail -1 | sed 's/^/  当前: /'
sleep 5
dmesg 2>/dev/null | grep -oE 'corrupt [0-9]+' | tail -1 | sed 's/^/  5秒后: /'

echo
echo "=== 7. 只读挂载测试（确认是否已自动只读）"
mount | grep ' / ' | sed 's/^/  /'
