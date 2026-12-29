#!/bin/sh
echo "=== 1. 那 12 条 btrfs 错误是什么"
dmesg 2>/dev/null | grep 'BTRFS' | tail -14 | sed 's/^/  /'

echo
echo "=== 2. 涉及哪些 inode"
dmesg 2>/dev/null | grep -oE 'ino [0-9]+' | sort -u | sed 's/^/  /'

echo
echo "=== 3. 定位这些 inode 对应的文件"
for ino in $(dmesg 2>/dev/null | grep -oE 'ino [0-9]+' | awk '{print $2}' | sort -u); do
  f=$(find / -xdev -inum "$ino" 2>/dev/null | head -1)
  echo "  ino $ino → ${f:-（找不到，可能已删除）}"
done

echo
echo "=== 4. 错误是否还在增长"
a=$(dmesg 2>/dev/null | grep -c 'BTRFS error')
echo "  当前: $a"
sleep 8
b=$(dmesg 2>/dev/null | grep -c 'BTRFS error')
echo "  8 秒后: $b  （$(( b - a )) 条新增）"

echo
echo "=== 5. btrfs 设备统计（corruption 是否还在涨）"
btrfs device stats / 2>/dev/null | sed 's/^/  /'

echo
echo "=== 6. 现在系统负载与服务"
echo "  负载: $(cat /proc/loadavg)"
echo "  失败服务:"
systemctl list-units --failed --no-pager 2>/dev/null | grep '●' | sed 's/^/    /' || echo "    (无)"
