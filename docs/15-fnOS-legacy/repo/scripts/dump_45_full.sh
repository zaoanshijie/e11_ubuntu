#!/bin/sh
# 从 .45 dump 整盘镜像（GPT + p1 + p2 + p3），gzip 压缩
#
# 写入地址约定（和现有 fnos_from_32mb_e11p15.img 一致）：
#   0x00000000  GPT（34 扇区）      -> fnos_gpt_0_33_new.bin
#   0x00000040  引导（不变）         -> cx3566z_boot_0x40_to_32mb.bin
#   0x00010000  p1+p2+p3（从 65536 扇区起） -> fnos_e11p16_full.img
set -u

DISK=/dev/mmcblk0
OUTDIR=/vol1/e11-image
SKIP_SECTOR=65536              # 0x10000 = p1 起始
TOTAL_SECTORS=$(cat /sys/class/block/mmcblk0/size)
COUNT_SECTORS=$(( TOTAL_SECTORS - SKIP_SECTOR ))
SKIP_MIB=$(( SKIP_SECTOR / 2048 ))
COUNT_MIB=$(( COUNT_SECTORS / 2048 ))

echo "=== 1. 参数"
echo "  整盘:      $TOTAL_SECTORS 扇区 = $(( TOTAL_SECTORS / 2048 )) MiB"
echo "  起始偏移:  $SKIP_SECTOR 扇区 = $SKIP_MIB MiB (0x10000)"
echo "  导出范围:  $COUNT_SECTORS 扇区 = $COUNT_MIB MiB"
echo "  输出目录:  $OUTDIR"

echo
echo "=== 2. 输出目录（/vol1 是 USB 盘，25G 可用）"
mkdir -p "$OUTDIR" || { echo "  ✗ 建目录失败"; exit 1; }
df -h /vol1 | tail -1 | sed 's/^/  /'
AVAIL=$(df -m /vol1 | tail -1 | awk '{print $4}')
echo "  可用 ${AVAIL} MiB"
# gzip 后大概 1.5-2G，但 dd 管道直接压缩，不落地 raw
if [ "$AVAIL" -lt 4096 ]; then
  echo "  ✗ /vol1 可用不足 4G，中止"; exit 1
fi
echo "  ✓ 够（管道直接 gzip，不落地 raw 文件）"

echo
echo "=== 3. 导出 GPT（前 34 扇区）"
dd if=$DISK of="$OUTDIR/fnos_gpt_0_33_new.bin" bs=512 count=34 2>&1 | tail -1 | sed 's/^/  /'
ls -l "$OUTDIR/fnos_gpt_0_33_new.bin" | awk '{printf "  ✓ %s B\n", $5}'
echo "  --- 验证 GPT 内容:"
sfdisk -d "$OUTDIR/fnos_gpt_0_33_new.bin" 2>/dev/null | grep -E '^/dev' | sed 's/^/    /' || \
  echo "    (sfdisk 读不了裸 GPT，正常，用 parted 看)"

echo
echo "=== 4. 导出 p1+p2+p3（管道 gzip）"
echo "  预计 5-15 分钟，取决于 eMMC 读速和 gzip"
START=$(date +%s)
dd if=$DISK bs=1M skip=$SKIP_MIB count=$COUNT_MIB 2>/dev/null | gzip -1 > "$OUTDIR/fnos_e11p16_full.img.gz"
RC=$?
END=$(date +%s)
echo "  dd|gzip 退出码: $RC"
echo "  耗时: $(( END - START )) 秒"
ls -lh "$OUTDIR/fnos_e11p16_full.img.gz" | awk '{printf "  ✓ 压缩后 %s\n", $5}'

echo
echo "=== 5. 校验"
echo "  gz md5: $(md5sum "$OUTDIR/fnos_e11p16_full.img.gz" | cut -d' ' -f1)"
echo "  --- 解压头 1MB 验证（应该能看到 ext4 超级块）:"
dd if="$OUTDIR/fnos_e11p16_full.img.gz" bs=1M count=1 2>/dev/null | gunzip 2>/dev/null | \
  dd bs=1024 skip=1024 count=1 2>/dev/null | strings | head -3 | sed 's/^/    /'

echo
echo "=== 6. 完成"
echo "  $OUTDIR/fnos_gpt_0_33_new.bin"
echo "  $OUTDIR/fnos_e11p16_full.img.gz"
echo
echo "  拉回本地:"
echo "    scp admin@<E11-LAN-IP>:$OUTDIR/fnos_gpt_0_33_new.bin ./"
echo "    scp admin@<E11-LAN-IP>:$OUTDIR/fnos_e11p16_full.img.gz ./"
