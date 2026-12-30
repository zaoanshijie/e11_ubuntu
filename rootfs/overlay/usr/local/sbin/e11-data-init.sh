#!/bin/bash
# AIUniBOX E11 数据分区（GPT p3, e11data）首次启动初始化，由 e11-data-init.service 调用。
#   1) 修复备份 GPT：镜像只写主 GPT（eMMC 0x0）到 p2 末尾，盘尾备份表仍是旧盘 GUID；
#      `sgdisk -e` 只会移动旧备份头（GUID 仍不一致，2026-12-23 实机证实无效），
#      需要用 gdisk 恢复菜单 `r` -> `d`（use main GPT header, rebuilding backup）从主表重建；
#   2) 若 p3 不是 ext4 或卷标不是 e11data（全新盘 / 从 fnOS btrfs 迁移），格式化为 ext4；
#   3) 挂载到 /data（fstab 条目为 noauto，由本脚本 mount）。
# ⚠️ 第 2 步会清空 p3 原有内容；刷机前请全盘备份。
set -euo pipefail

PARTUUID="${E11_DATA_PARTUUID:-@PARTUUID_DATA@}"
FS_UUID="${E11_DATA_FS_UUID:-@FS_UUID_DATA@}"
DATADIR=/data
DEV="/dev/disk/by-partuuid/$PARTUUID"

log() { echo "[e11-data-init] $*"; }

# Only the eMMC root may repair its GPT or initialize p3. Fail closed.
root_source="$(findmnt -nro SOURCE / 2>/dev/null || true)"
if [ "$(readlink -f -- "$root_source" 2>/dev/null || true)" != /dev/mmcblk0p2 ]; then
    log "Not running from eMMC p2; skipping eMMC initialization"
    exit 0
fi

# 等待 p3 设备节点（GPT 由刷机写入，内核按主 GPT 建立分区节点）
for _ in $(seq 1 20); do
    [ -b "$DEV" ] && break
    sleep 1
done
if [ ! -b "$DEV" ]; then
    log "未找到数据分区 $DEV（GPT 未刷写或 p3 不存在），跳过 /data 初始化"
    exit 0
fi

# 重建备份 GPT（仅当校验发现问题；从主 GPT 重建备份头/分区表，不改主分区表）。
# 注意：sgdisk -e 只把旧备份头移到盘尾，不会改写其 disk GUID，不能消除
# "GPT:disk_guids don't match"；gdisk 的 recovery `d` 才是 use main -> rebuild backup。
if [ -b /dev/mmcblk0 ] && command -v sgdisk >/dev/null 2>&1; then
    GPT_VERIFY="$(sgdisk -v /dev/mmcblk0 2>&1 || true)"
    if [[ "$GPT_VERIFY" != *"No problems found"* ]]; then
        if command -v gdisk >/dev/null 2>&1; then
            log "GPT 校验异常，使用 gdisk 从主 GPT 重建备份 GPT"
            if ! printf 'r\nd\nw\ny\n' | gdisk /dev/mmcblk0 >/dev/null 2>&1; then
                log "gdisk 重建备份 GPT 失败（忽略，稍后可手动修复）"
            fi
        else
            log "检测到 GPT 问题但缺少 gdisk，跳过备份 GPT 重建"
        fi
    fi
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
