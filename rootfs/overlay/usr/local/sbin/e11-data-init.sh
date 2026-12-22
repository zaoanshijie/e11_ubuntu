#!/bin/bash
# AIUniBOX E11 数据分区（GPT p3, e11data）首次启动初始化，由 e11-data-init.service 调用。
#   1) 修复备份 GPT：镜像只写主 GPT（eMMC 0x0）到 p2 末尾，盘尾备份表用 sgdisk -e 按主表重建；
#   2) 若 p3 不是 ext4 或卷标不是 e11data（全新盘 / 从 fnOS btrfs 迁移），格式化为 ext4；
#   3) 挂载到 /data（fstab 条目为 noauto，由本脚本 mount）。
# ⚠️ 第 2 步会清空 p3 原有内容；刷机前请全盘备份。
set -euo pipefail

PARTUUID="${E11_DATA_PARTUUID:-@PARTUUID_DATA@}"
FS_UUID="${E11_DATA_FS_UUID:-@FS_UUID_DATA@}"
DATADIR=/data
DEV="/dev/disk/by-partuuid/$PARTUUID"

log() { echo "[e11-data-init] $*"; }

# 等待 p3 设备节点（GPT 由刷机写入，内核按主 GPT 建立分区节点）
for _ in $(seq 1 20); do
    [ -b "$DEV" ] && break
    sleep 1
done
if [ ! -b "$DEV" ]; then
    log "未找到数据分区 $DEV（GPT 未刷写或 p3 不存在），跳过 /data 初始化"
    exit 0
fi

# 重建备份 GPT（幂等；仅移动/写入盘尾备份表，不改主分区表）
if [ -b /dev/mmcblk0 ] && command -v sgdisk >/dev/null 2>&1; then
    sgdisk -e /dev/mmcblk0 >/dev/null 2>&1 || log "sgdisk -e 失败（忽略，稍后可手动修复）"
fi

TYPE="$(blkid -p -o value -s TYPE "$DEV" 2>/dev/null || true)"
LABEL="$(blkid -p -o value -s LABEL "$DEV" 2>/dev/null || true)"
if [ "$TYPE" != "ext4" ] || [ "$LABEL" != "e11data" ]; then
    log "格式化 $DEV（原类型=${TYPE:-无}，原卷标=${LABEL:-无}）为 ext4，卷标 e11data，UUID $FS_UUID"
    mkfs.ext4 -q -F -L e11data -U "$FS_UUID" -m 1 "$DEV"
fi

mkdir -p "$DATADIR"
if ! mountpoint -q "$DATADIR"; then
    mount "$DATADIR"
fi

# 给默认用户（uid 1000，通常为 e11）一个可写目录
mkdir -p "$DATADIR/e11"
chown 1000:1000 "$DATADIR/e11" 2>/dev/null || true

log "完成：$DATADIR 已挂载（$(df -h --output=size,used,avail "$DATADIR" | tail -n 1 | xargs)）"
