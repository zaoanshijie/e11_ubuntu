#!/bin/sh
# 用 sfdisk 精确缩小 p2（保留 type GUID / label / 其他分区）
set -u
DISK=/dev/mmcblk0
P2_START=876544
NEW_END_SECTOR=21979136        # 10732 MiB
NEW_SIZE=$(( NEW_END_SECTOR - P2_START ))   # 21102592 扇区 = 10304 MiB
ORIG_SIZE=59678720             # 29140 MiB

echo "=== 1. 前置检查：btrfs 必须已经是 10G"
DS=$(btrfs filesystem usage / 2>/dev/null | grep -E '^\s+Device size:' | awk '{print $3}')
echo "  btrfs Device size: $DS"
case "$DS" in
  10.*) echo "  ✓ OK" ;;
  *) echo "  ✗ 不是 10G，中止"; exit 1 ;;
esac

echo
echo "=== 2. 目标"
echo "  p2 start:     $P2_START 扇区（不变）"
echo "  p2 原 size:   $ORIG_SIZE 扇区 = $(( ORIG_SIZE / 2048 )) MiB"
echo "  p2 新 size:   $NEW_SIZE 扇区 = $(( NEW_SIZE / 2048 )) MiB"
echo "  btrfs 10GiB:  20971520 扇区 = 10240 MiB"
echo "  余量:         $(( (NEW_SIZE - 20971520) / 2048 )) MiB"

echo
echo "=== 3. 安全检查"
if [ "$NEW_SIZE" -lt 20971520 ]; then
  echo "  ✗ 分区比 btrfs 小，危险，中止"; exit 1
fi
echo "  ✓ 分区 $(( NEW_SIZE / 2048 )) MiB >= btrfs 10240 MiB"

echo
echo "=== 4. 导出当前分区表"
sfdisk -d $DISK > /tmp/gpt_orig.txt 2>&1
cp /tmp/gpt_orig.txt /var/backups/e11-fnos/gpt-sfdisk-$(date +%Y%m%d-%H%M%S).txt
echo "  ✓ 已备份"
echo "  --- p2 原始行:"
grep 'p2 :' /tmp/gpt_orig.txt | sed 's/^/    /'

echo
echo "=== 5. 用 python 精确改 p2 的 size（容忍 sfdisk 的空格对齐）"
python3 - "$P2_START" "$ORIG_SIZE" "$NEW_SIZE" <<'PYEOF'
import re, sys
start, orig, new = sys.argv[1], sys.argv[2], sys.argv[3]
src = '/tmp/gpt_orig.txt'
dst = '/tmp/gpt_new.txt'
txt = open(src, encoding='utf-8').read()

# 匹配 p2 那一行里的 size=数值（start 必须是 P2_START，防止误改别的分区）
pat = re.compile(r'(start=\s*' + re.escape(start) + r',\s*size=\s*)' + re.escape(orig))
hits = pat.findall(txt)
if len(hits) != 1:
    print("  ✗ 匹配到 %d 处，应为 1 处，中止" % len(hits))
    sys.exit(1)
out = pat.sub(lambda m: m.group(1) + new, txt)
open(dst, 'w', encoding='utf-8').write(out)
print("  ✓ 已生成 %s" % dst)
PYEOF
RC=$?
if [ $RC -ne 0 ]; then
  echo "  ✗ python 改写失败，中止"; exit 1
fi

echo "  --- p2 改后行:"
grep 'p2 :' /tmp/gpt_new.txt | sed 's/^/    /'

echo
echo "=== 6. 复核改动"
if grep -qE "start=\s*${P2_START}, size=\s*${NEW_SIZE}" /tmp/gpt_new.txt; then
  echo "  ✓ p2 size = $NEW_SIZE"
else
  echo "  ✗ p2 size 没改对，中止"; exit 1
fi
if grep -qE 'start=\s*65536, size=\s*778240' /tmp/gpt_new.txt; then
  echo "  ✓ p1 未被改动"
else
  echo "  ✗ p1 被动了！中止"
  grep 'p1 :' /tmp/gpt_new.txt | sed 's/^/    /'
  exit 1
fi
# type GUID 必须没变
if grep -q '0FC63DAF-8483-4772-8E79-3D69D8477DE4' /tmp/gpt_new.txt; then
  echo "  ✓ p2 type GUID 保留"
else
  echo "  ✗ p2 type GUID 丢了！中止"; exit 1
fi
if grep -q '40DA4F94-BAA7-EF43-8A77-E701E5EFDE2F' /tmp/gpt_new.txt; then
  echo "  ✓ p2 PARTUUID 保留"
else
  echo "  ✗ p2 PARTUUID 丢了！中止"; exit 1
fi

echo
echo "=== 7. 写入分区表"
sfdisk --no-reread --force $DISK < /tmp/gpt_new.txt 2>&1 | sed 's/^/  /'
echo "  退出码: $?"

echo
echo "=== 8. 验证分区表"
parted -s $DISK unit MiB print free 2>&1 | sed 's/^/  /'

echo
echo "=== 9. 复核分区大小"
P2_SIZE=$(parted -s $DISK unit MiB print 2>/dev/null | awk '$1=="2" {gsub(/MiB/,"",$4); print $4}')
echo "  p2 新大小: ${P2_SIZE} MiB"
if [ -n "$P2_SIZE" ] && [ "$P2_SIZE" -ge 10240 ]; then
  echo "  ✓ >= btrfs 10240 MiB，安全"
else
  echo "  ✗ 分区 ${P2_SIZE} MiB < 10240！回滚"
  sfdisk --no-reread --force $DISK < /tmp/gpt_orig.txt 2>&1 | sed 's/^/    /'
  echo "  已还原"
  exit 1
fi

echo
echo "=== 10. 剩余未分区空间"
FREE=$(parted -s $DISK unit MiB print free 2>/dev/null | grep -i 'free space' | tail -1 | awk '{gsub(/MiB/,"",$4); print $4}')
echo "  可建存储空间: ${FREE} MiB ≈ $(awk -v f="$FREE" 'BEGIN{printf "%.1f", f/1024}') GiB"

echo
echo "=== 11. 内核还没重读（正常，重启后生效）"
echo "  内核眼里 p2: $(( $(cat /sys/class/block/mmcblk0p2/size) / 2048 )) MiB"
echo "  btrfs 10G 跑在更大的分区上 —— 系统此刻完好"

echo
echo "=== 12. 回滚命令"
echo "  sfdisk --no-reread --force $DISK < /var/backups/e11-fnos/gpt-sfdisk-*.txt"
echo "  btrfs filesystem resize max /"
