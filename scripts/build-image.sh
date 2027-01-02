#!/usr/bin/env bash
# 组装 E11 Ubuntu 可刷写产物。
#
# 输入（out/ 目录，来自 build-kernel.sh 与 build-rootfs.sh）:
#   e11-kernel-<ver>.tar.zst
#   ubuntu-rootfs.tar.zst
# 分区布局与飞牛 fnOS 的整盘 GPT 骨架一致（512 B 扇区，总 61,194,240 扇区 = 29.18 GiB）：
#   p1 e11boot  LBA 65,536   (32 MiB)   380 MiB    ext4  /boot（Image、initrd、dtb、boot.scr）
#   p2 e11root  LBA 876,544  (428 MiB)  10,304 MiB ext4  /（Ubuntu 24.04 rootfs）
#   p3 e11data  LBA 21,981,184          19,146 MiB ext4 /data（不在刷机镜像内，首启自动格式化挂载）
# 主 GPT 写 eMMC 0x00000000；合并镜像从 0x00010000（32 MiB）起写到 p2 末尾（10,700 MiB）。
#
# 输出（out/ 目录）:
#   e11-ubuntu-gpt.bin              写入 eMMC 0x00000000（17,408 B，主 GPT）
#   e11-boot.ext4.zst               380 MiB boot 分区镜像（ext4，可单独回滚 boot）
#   e11-ubuntu-from32mb.img.zst     从 eMMC 0x00010000（32 MiB）起写入：boot + rootfs（10,700 MiB）
#   e11-ubuntu-usb.img.zst          U 盘整盘镜像（独立 GPT/固定 UUID/卷标 e11rootusb；GPT + p1 boot + p2 rootfs）
#   boot.cmd / boot.scr / fnEnv.txt / image-manifest.txt / usb-image-manifest.txt / sha256sums.txt
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT:-$ROOT/out}"
WORK="${WORK:-$ROOT/.work/image}"
# p2 根分区默认 10,304 MiB（与 fnOS p2 边界一致）；p3 数据分区起点/大小随 ROOT_MIB 与 TOTAL_SECTORS 自动推算
ROOT_MIB="${ROOT_MIB:-10304}"
TOTAL_SECTORS="${TOTAL_SECTORS:-61194240}"   # 32GB eMMC 全盘 29.18 GiB（与 fnOS GPT 一致）
BOOT_MIB=380

# GPT 布局（扇区，1 扇区 = 512 B）
BOOT_START=65536        # 32 MiB（与 RKDevTool 0x00010000 对齐）
BOOT_SECTORS=$((BOOT_MIB * 2048))
ROOT_START=876544       # 428 MiB（沿用 fnOS 布局的起始 LBA）
ROOT_SECTORS=$((ROOT_MIB * 2048))
DATA_START=$((ROOT_START + ROOT_SECTORS + 2048))   # p2 后再空 1 MiB，默认 21,981,184（同 fnOS p3）
DATA_END=$((TOTAL_SECTORS - 2049))                 # 默认 61,192,191；末尾留 1 MiB + 备份 GPT 33 扇区
DATA_SECTORS=$((DATA_END - DATA_START + 1))
[ "$DATA_SECTORS" -gt 0 ] || { echo "[build-image] ERROR: TOTAL_SECTORS 过小，无空间创建 p3 数据分区" >&2; exit 1; }

# 固定 UUID，保证 boot.cmd 中的 root=PARTUUID 可复现
DISK_GUID="0e110000-0000-4000-8000-e11b00700000"
PARTUUID_BOOT="0e110001-0000-4000-8000-e11b00700001"
PARTUUID_ROOT="0e110002-0000-4000-8000-e11b00700002"
PARTUUID_DATA="0e110003-0000-4000-8000-e11b00700003"
FS_UUID_BOOT="e11b0070-0000-4000-8000-000000000001"
FS_UUID_ROOT="e11b0070-0000-4000-8000-000000000002"
FS_UUID_DATA="e11b0070-0000-4000-8000-000000000003"

# USB 整盘镜像（U 盘直启动）：与 eMMC 完全独立的 GUID/PARTUUID/卷标，避免同时插盘时混淆
USB_DISK_GUID="0e110100-0000-4000-8000-e11b00a00000"
USB_PARTUUID_BOOT="0e110011-0000-4000-8000-e11b00a00001"
USB_PARTUUID_ROOT="0e110012-0000-4000-8000-e11b00a00002"
USB_FS_UUID_BOOT="e11b00a0-0000-4000-8000-000000000001"
USB_FS_UUID_ROOT="e11b00a0-0000-4000-8000-000000000002"
USB_ROOT_LABEL="e11rootusb"
USB_BOOT_START=2048                    # 1 MiB
USB_ROOT_MIB="${USB_ROOT_MIB:-$ROOT_MIB}"
USB_ROOT_START=$((USB_BOOT_START + BOOT_MIB * 2048))
USB_ROOT_SECTORS=$((USB_ROOT_MIB * 2048))
USB_TOTAL_SECTORS=$((USB_ROOT_START + USB_ROOT_SECTORS + 2048))   # 尾部留 1 MiB（含备份 GPT）

log() { echo "[build-image] $*"; }
die() { echo "[build-image] ERROR: $*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "请以普通用户运行，脚本内部按需使用 sudo"
for t in curl wget mount chroot mkimage mke2fs sgdisk zstd dd truncate sha256sum; do
    command -v "$t" >/dev/null || die "缺少命令: $t（见 docs/06-构建与产物.md 依赖列表）"
done
command -v qemu-aarch64-static >/dev/null || die "缺少 qemu-aarch64-static"

mkdir -p "$OUT" "$WORK"
KERNEL_TAR="$(ls -1 "$OUT"/e11-kernel-*.tar.zst 2>/dev/null | head -1 || true)"
ROOTFS_TAR="$OUT/ubuntu-rootfs.tar.zst"
[ -n "$KERNEL_TAR" ] || die "未找到 out/e11-kernel-*.tar.zst（先运行 scripts/build-kernel.sh full）"
[ -s "$ROOTFS_TAR" ] || die "未找到 out/ubuntu-rootfs.tar.zst（先运行 scripts/build-rootfs.sh）"

log "使用内核包: $KERNEL_TAR"
rm -rf "$WORK/kernel"
mkdir -p "$WORK/kernel"
tar --zstd -xf "$KERNEL_TAR" -C "$WORK/kernel"

KVER="$(cat "$WORK/kernel/kernel-version.txt")"
[ -f "$WORK/kernel/Image" ] || die "内核包缺少 Image"
[ -f "$WORK/kernel/rk3566-e11.dtb" ] || die "内核包缺少 rk3566-e11.dtb"
[ -d "$WORK/kernel/modules/lib/modules/$KVER" ] || die "内核包缺少模块目录 $KVER"
log "内核版本: $KVER"
# Private opt-in only. Never include vendor firmware in the public kernel tar.
if [[ -n ${E11_BT_LOCAL:-} ]]; then
    [[ -z ${CI:-} && $KVER == 6.18.70 ]] || die 'Bluetooth supplement is local-only for 6.18.70'
    bt=$(realpath "$E11_BT_LOCAL")
    [[ $bt/ != "$(realpath "$OUT")/"* ]] || die 'keep private files outside OUT'
    bash "$ROOT/scripts/check-bt-local.sh" "$bt" "$WORK/kernel"
    install -m644 "$bt/Image" "$WORK/kernel/Image"
    install -m644 "$bt/rk3566-e11.dtb" "$WORK/kernel/rk3566-e11.dtb"
    mkdir "$WORK/kernel/modules/lib/modules/$KVER/updates"
    install -m644 "$bt"/{hci_uart,btrtl}.ko "$WORK/kernel/modules/lib/modules/$KVER/updates/"
    log 'PRIVATE: images contain vendor firmware; do not publish'
fi

log "解压 Ubuntu rootfs"
ROOTFS="$WORK/rootfs"
sudo rm -rf "$ROOTFS"
sudo mkdir -p "$ROOTFS"
sudo tar --zstd -xpf "$ROOTFS_TAR" -C "$ROOTFS" --numeric-owner
if [[ -n ${E11_BT_LOCAL:-} ]]; then
    sudo install -d -m755 "$ROOTFS/usr/lib/firmware/rtl_bt"
    sudo install -m644 "$bt"/rtl_bt/rtl8822es_{fw,config}.bin "$ROOTFS/usr/lib/firmware/rtl_bt/"
    test -x "$ROOTFS/usr/bin/btmgmt" || die 'BlueZ missing from private rootfs'
fi
if [[ -d $WORK/kernel/lab ]]; then
    (cd "$WORK/kernel/lab" && sha256sum -c SHA256SUMS)
    lab="$ROOTFS/opt/e11/lab"
    sudo install -d "$lab"
    sudo install -m644 "$WORK/kernel/lab/"* "$lab/"
    sudo install -m755 "$ROOT/tools/"e11-pan*.py "$ROOT/scripts/"test-{camera-lab,camera-sequence,usb-boot-lab}.sh "$lab/"
fi
sudo install -Dm755 "$ROOT/tools/e11-storage.py" "$ROOTFS/usr/local/sbin/e11-info"
sudo ln -sfn e11-info "$ROOTFS/usr/local/sbin/e11-install"

# rootfs overlay 中的 @PARTUUID_DATA@ / @FS_UUID_DATA@ 占位符在此替换（与 GPT p3 保持单一事实来源）
log "注入数据分区首启配置（PARTUUID=$PARTUUID_DATA）"
for f in "$ROOTFS/etc/fstab" "$ROOTFS/etc/systemd/system/e11-data-init.service" \
         "$ROOTFS/usr/local/sbin/e11-data-init.sh"; do
    [ -f "$f" ] || die "rootfs 缺少数据分区初始化文件: $f"
    sudo sed -i "s|@PARTUUID_DATA@|$PARTUUID_DATA|g; s|@FS_UUID_DATA@|$FS_UUID_DATA|g" "$f"
done
sudo chmod 0755 "$ROOTFS/usr/local/sbin/e11-data-init.sh"

# 确认 arm64 binfmt 已注册
if [ ! -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]; then
    sudo systemctl restart systemd-binfmt 2>/dev/null || true
fi
if [ ! -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]; then
    sudo update-binfmts --enable qemu-aarch64 2>/dev/null || true
fi
[ -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ] || die "未注册 qemu-aarch64 binfmt"

log "注入内核模块并生成 initramfs（chroot + qemu）"
sudo mkdir -p "$ROOTFS/lib/modules" "$ROOTFS/boot"
sudo rm -rf "$ROOTFS/lib/modules/$KVER"
sudo cp -a "$WORK/kernel/modules/lib/modules/$KVER" "$ROOTFS/lib/modules/$KVER"
sudo rm -f "$ROOTFS/lib/modules/$KVER/build" "$ROOTFS/lib/modules/$KVER/source"
[ -n "$(find "$ROOTFS/lib/modules/$KVER" -name '*.ko*' -print -quit)" ] || die "rootfs 模块注入失败: $ROOTFS/lib/modules/$KVER"
sudo cp "$(command -v qemu-aarch64-static)" "$ROOTFS/usr/bin/qemu-aarch64-static"

cleanup() {
    local path failed=0
    for path in dev/pts dev proc sys; do
        if mountpoint -q "$ROOTFS/$path"; then
            sudo umount "$ROOTFS/$path" || failed=1
        fi
    done
    return "$failed"
}
trap cleanup EXIT
sudo mount --bind /dev "$ROOTFS/dev"
sudo mount --bind /dev/pts "$ROOTFS/dev/pts"
sudo mount -t proc proc "$ROOTFS/proc"
sudo mount -t sysfs sysfs "$ROOTFS/sys"

sudo chroot "$ROOTFS" /usr/bin/qemu-aarch64-static /bin/bash -euxc "
    depmod -a $KVER || echo 'WARN: depmod 报错（可能是无关模块的依赖环），继续检查 modules.dep'
    test -s /lib/modules/$KVER/modules.dep
    update-initramfs -c -k $KVER
"
INITRD="$ROOTFS/boot/initrd.img-$KVER"
[ -s "$INITRD" ] || die "initramfs 未生成: $INITRD"
cp "$INITRD" "$WORK/initrd.img"
sudo rm -f "$ROOTFS/usr/bin/qemu-aarch64-static" "$ROOTFS"/boot/initrd.img-*
cleanup
trap - EXIT
log "initramfs 大小: $(stat -c%s "$WORK/initrd.img") bytes"

# 成品 U-Boot 2017.09 的 booti 不接受裸 initramfs（会报 Wrong Ramdisk Image Format），
# 封装成 legacy uImage ramdisk：-C none 保留 Ubuntu 的 zstd cpio 原样，由内核自行解压
# （旧 U-Boot 没有 zstd 解压能力，不能用 -C zstd/gzip 欺骗它）。
mkimage -A arm64 -O linux -T ramdisk -C none -a 0 -e 0 -n "E11 initramfs ${KVER}" \
    -d "$WORK/initrd.img" "$WORK/uInitrd" >/dev/null
[ -s "$WORK/uInitrd" ] || die "uInitrd 生成失败"
log "uInitrd 大小: $(stat -c%s "$WORK/uInitrd") bytes（legacy uImage ramdisk，-C none）"

# ---- boot 分区内容 ----
log "准备 boot 分区内容"
BOOTDIR="$WORK/boot-root"
rm -rf "$BOOTDIR"
mkdir -p "$BOOTDIR/dtb/rockchip"
cp "$WORK/kernel/Image" "$BOOTDIR/Image"
cp "$WORK/kernel/rk3566-e11.dtb" "$BOOTDIR/dtb/rockchip/rk3566-e11.dtb"
cp "$WORK/uInitrd" "$BOOTDIR/uInitrd"
cp "$ROOT/boot/fnEnv.txt" "$BOOTDIR/fnEnv.txt"
sed "s/@ROOT_PARTUUID@/$PARTUUID_ROOT/g" "$ROOT/boot/boot.cmd.in" > "$WORK/boot.cmd"
mkimage -C none -A arm -T script -d "$WORK/boot.cmd" "$BOOTDIR/boot.scr" >/dev/null
cp "$WORK/boot.cmd" "$BOOTDIR/boot.cmd"
cp "$WORK/boot.cmd" "$OUT/boot.cmd"
cp "$BOOTDIR/boot.scr" "$OUT/boot.scr"
cp "$ROOT/boot/fnEnv.txt" "$OUT/fnEnv.txt"
cp "$WORK/initrd.img" "$OUT/initrd.img-${KVER}"
cp "$WORK/uInitrd" "$OUT/uInitrd-${KVER}"

# ---- 生成 ext4 分区镜像（mke2fs -d，无需 loop）----
log "生成 boot.ext4（${BOOT_MIB} MiB）"
rm -f "$WORK/boot.ext4"
truncate -s "${BOOT_MIB}M" "$WORK/boot.ext4"
# 旧版 U-Boot 的 ext4 驱动对 metadata_csum / orphan_file 支持不确定，boot 分区关闭这两个特性
sudo mke2fs -q -t ext4 -F -L e11boot -U "$FS_UUID_BOOT" \
    -O ^metadata_csum,^orphan_file -d "$BOOTDIR" "$WORK/boot.ext4"
sudo chown "$(id -u):$(id -g)" "$WORK/boot.ext4"

log "生成 rootfs.ext4（${ROOT_MIB} MiB）"
rm -f "$WORK/rootfs.ext4"
truncate -s "${ROOT_MIB}M" "$WORK/rootfs.ext4"
sudo mke2fs -q -t ext4 -F -L e11root -U "$FS_UUID_ROOT" \
    -d "$ROOTFS" "$WORK/rootfs.ext4"
sudo chown "$(id -u):$(id -g)" "$WORK/rootfs.ext4"

# ---- GPT ----
log "生成 GPT（p1 boot@LBA $BOOT_START，p2 root@LBA $ROOT_START，p3 data@LBA $DATA_START–$DATA_END，总 ${TOTAL_SECTORS} 扇区）"
DISK="$WORK/disk.img"
rm -f "$DISK"
truncate -s $((TOTAL_SECTORS * 512)) "$DISK"
sgdisk -Z "$DISK" >/dev/null 2>&1 || true
sgdisk -a 1 -U "$DISK_GUID" \
    -n "1:${BOOT_START}:+${BOOT_MIB}M" -t 1:8300 -u "1:${PARTUUID_BOOT}" -c 1:e11boot \
    -n "2:${ROOT_START}:+${ROOT_MIB}M" -t 2:8300 -u "2:${PARTUUID_ROOT}" -c 2:e11root \
    -n "3:${DATA_START}:${DATA_END}" -t 3:8300 -u "3:${PARTUUID_DATA}" -c 3:e11data \
    "$DISK" >/dev/null
sgdisk -v "$DISK" >/dev/null || die "GPT 校验失败"
# 仅取前 34 扇区（保护 MBR + 主 GPT 头 + 主分区表）；备份 GPT 由设备首启 e11-data-init 用 gdisk 恢复菜单（r→d→w→y）从主 GPT 重建（sgdisk -e 只移动旧备份头，不修 disk GUID）
dd if="$DISK" of="$OUT/e11-ubuntu-gpt.bin" bs=512 count=34 status=none

# ---- 合并镜像（从 32 MiB 起：boot 380 MiB + 16 MiB 间隔 + rootfs 10,304 MiB = 10,700 MiB）----
log "生成从 32 MiB 起写入的合并镜像（boot + rootfs，$(( (ROOT_START + ROOT_SECTORS - BOOT_START) / 2048 )) MiB）"
COMBINED="$WORK/from32mb.img"
COMBINED_BYTES=$(( (ROOT_START + ROOT_SECTORS) * 512 - BOOT_START * 512 ))
rm -f "$COMBINED"
truncate -s "$COMBINED_BYTES" "$COMBINED"
dd if="$WORK/boot.ext4" of="$COMBINED" bs=1M seek=0 conv=notrunc,sparse status=none
ROOT_OFFSET_MIB=$(( (ROOT_START - BOOT_START) / 2048 ))
dd if="$WORK/rootfs.ext4" of="$COMBINED" bs=1M seek="$ROOT_OFFSET_MIB" \
    conv=notrunc,sparse status=none

log "压缩 eMMC 产物"
zstd -T0 -3 -q -f -o "$OUT/e11-boot.ext4.zst" "$WORK/boot.ext4"
zstd -T0 -3 -q -f -o "$OUT/e11-ubuntu-from32mb.img.zst" "$COMBINED"
rm -f "$WORK/boot.ext4" "$WORK/rootfs.ext4" "$WORK/from32mb.img" "$DISK"

# ---- USB 整盘镜像：GPT + p1 boot(380 MiB) + p2 rootfs(10,304 MiB) ----
# USB p2 文件系统 UUID 用于 root=，fstab 根分区卷标改为 e11rootusb；
# USB 只有两个分区；/data 留在 USB 根文件系统，禁止继承 eMMC 初始化逻辑。
log "生成 USB 整盘镜像（GPT + boot + rootfs，${USB_TOTAL_SECTORS} 扇区 = $((USB_TOTAL_SECTORS * 512)) B）"
USB_BOOTDIR="$WORK/usb-boot-root"
rm -rf "$USB_BOOTDIR"
cp -a "$BOOTDIR" "$USB_BOOTDIR"
rm -f "$USB_BOOTDIR/boot.cmd" "$USB_BOOTDIR/boot.scr"
# Ubuntu wait-for-root resolves the filesystem UUID promptly on USB.
sed -e "s/PARTUUID=@ROOT_PARTUUID@/UUID=$USB_FS_UUID_ROOT/g" \
    -e "s/@ROOT_PARTUUID@/$USB_PARTUUID_ROOT/g" "$ROOT/boot/boot.cmd.in" > "$WORK/usb-boot.cmd"
grep -Fxq "setenv e11_root \"UUID=$USB_FS_UUID_ROOT\"" "$WORK/usb-boot.cmd" || die 'USB root UUID mismatch'
mkimage -C none -A arm -T script -d "$WORK/usb-boot.cmd" "$USB_BOOTDIR/boot.scr" >/dev/null
cp "$WORK/usb-boot.cmd" "$USB_BOOTDIR/boot.cmd"
cp "$WORK/usb-boot.cmd" "$OUT/usb-boot.cmd"
cp "$USB_BOOTDIR/boot.scr" "$OUT/usb-boot.scr"

log "生成 usb-boot.ext4（${BOOT_MIB} MiB）"
USB_BOOT_IMG="$WORK/usb-boot.ext4"
rm -f "$USB_BOOT_IMG"
truncate -s "${BOOT_MIB}M" "$USB_BOOT_IMG"
sudo mke2fs -q -t ext4 -F -L e11boot -U "$USB_FS_UUID_BOOT" \
    -O ^metadata_csum,^orphan_file -d "$USB_BOOTDIR" "$USB_BOOT_IMG"
sudo chown "$(id -u):$(id -g)" "$USB_BOOT_IMG"
# mke2fs -d skips zero blocks. Vendor U-Boot is very slow reading sparse Image.
(
    mnt=$(mktemp -d "$WORK/usb-boot.XXXXXX")
    trap 'if mountpoint -q "$mnt"; then sudo umount "$mnt" || exit 1; fi; rmdir "$mnt"' EXIT
    sudo mount -o loop,nodev,nosuid "$USB_BOOT_IMG" "$mnt"
    sudo dd if="$USB_BOOTDIR/Image" of="$mnt/Image.dense" bs=1M conv=fsync status=none
    sudo cmp "$USB_BOOTDIR/Image" "$mnt/Image.dense"
    test "$(( $(stat -c %b "$mnt/Image.dense") * 512 ))" -ge "$(stat -c %s "$USB_BOOTDIR/Image")" || die 'Sparse USB kernel'
    sudo mv -T "$mnt/Image.dense" "$mnt/Image"
    sudo umount "$mnt"
)

log "生成 usb-rootfs.ext4（${USB_ROOT_MIB} MiB，卷标 ${USB_ROOT_LABEL}）"
sudo cp "$ROOTFS/etc/fstab" "$WORK/fstab.emmc.bak"
sudo sed -i "s|^LABEL=e11root |LABEL=${USB_ROOT_LABEL} |" "$ROOTFS/etc/fstab"
grep -q "^LABEL=${USB_ROOT_LABEL} / " "$ROOTFS/etc/fstab" || die "USB rootfs fstab 根分区卷标改写失败"
# eMMC images are complete; this staging tree is discarded after USB packing.
sudo sed -i -E '/^[^#[:space:]]+[[:space:]]+\/data[[:space:]]/d; /^# .*e11-data-init/d' "$ROOTFS/etc/fstab"
sudo mkdir -p "$ROOTFS/data"
usb_unit="$ROOTFS/etc/systemd/system/e11-data-init.service"
sudo rm -f "$ROOTFS/etc/systemd/system/multi-user.target.wants/e11-data-init.service" "$usb_unit" "$ROOTFS/usr/local/sbin/e11-data-init.sh"
sudo ln -s /dev/null "$usb_unit"
[[ "$(readlink "$usb_unit")" == /dev/null && ! -e "$ROOTFS/usr/local/sbin/e11-data-init.sh" ]] || die "USB data-init isolation failed"
if grep -Eq '[[:space:]]/data[[:space:]]' "$ROOTFS/etc/fstab"; then die "USB fstab still references /data"; fi
USB_ROOTFS_IMG="$WORK/usb-rootfs.ext4"
rm -f "$USB_ROOTFS_IMG"
truncate -s "${USB_ROOT_MIB}M" "$USB_ROOTFS_IMG"
sudo mke2fs -q -t ext4 -F -L "$USB_ROOT_LABEL" -U "$USB_FS_UUID_ROOT" \
    -d "$ROOTFS" "$USB_ROOTFS_IMG"
sudo chown "$(id -u):$(id -g)" "$USB_ROOTFS_IMG"
sudo cp "$WORK/fstab.emmc.bak" "$ROOTFS/etc/fstab"

USBDISK="$WORK/usb-disk.img"
rm -f "$USBDISK"
truncate -s $((USB_TOTAL_SECTORS * 512)) "$USBDISK"
sgdisk -Z "$USBDISK" >/dev/null 2>&1 || true
sgdisk -a 1 -U "$USB_DISK_GUID" \
    -n "1:${USB_BOOT_START}:+${BOOT_MIB}M" -t 1:8300 -u "1:${USB_PARTUUID_BOOT}" -c 1:e11boot \
    -n "2:${USB_ROOT_START}:+${USB_ROOT_MIB}M" -t 2:8300 -u "2:${USB_PARTUUID_ROOT}" -c 2:e11root \
    "$USBDISK" >/dev/null
sgdisk -v "$USBDISK" >/dev/null || die "USB 镜像 GPT 校验失败"
dd if="$USB_BOOT_IMG" of="$USBDISK" bs=1M seek=$((USB_BOOT_START / 2048)) conv=notrunc,sparse status=none
dd if="$USB_ROOTFS_IMG" of="$USBDISK" bs=1M seek=$((USB_ROOT_START / 2048)) conv=notrunc,sparse status=none
zstd -T0 -3 -q -f -o "$OUT/e11-ubuntu-usb.img.zst" "$USBDISK"
( cd "$OUT" && sha256sum e11-ubuntu-usb.img.zst > e11-ubuntu-usb.img.zst.sha256 )
USB_IMAGE_SHA256="$(awk '{print $1}' "$OUT/e11-ubuntu-usb.img.zst.sha256")"
rm -f "$USB_BOOT_IMG" "$USB_ROOTFS_IMG" "$USBDISK" "$WORK/fstab.emmc.bak"
sudo rm -rf "$ROOTFS" "$USB_BOOTDIR"

{
    echo "kernel_version=$KVER"
    echo "root_mib=$ROOT_MIB"
    echo "boot_start_lba=$BOOT_START"
    echo "root_start_lba=$ROOT_START"
    echo "data_start_lba=$DATA_START"
    echo "data_end_lba=$DATA_END"
    echo "data_mib=$((DATA_SECTORS / 2048))"
    echo "total_sectors=$TOTAL_SECTORS"
    echo "from32mb_bytes=$COMBINED_BYTES"
    echo "partuuid_boot=$PARTUUID_BOOT"
    echo "partuuid_root=$PARTUUID_ROOT"
    echo "partuuid_data=$PARTUUID_DATA"
    echo "fs_uuid_boot=$FS_UUID_BOOT"
    echo "fs_uuid_root=$FS_UUID_ROOT"
    echo "fs_uuid_data=$FS_UUID_DATA"
    echo "disk_guid=$DISK_GUID"
    echo "build_date=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "git_commit=${GITHUB_SHA:-$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)}"
} > "$OUT/image-manifest.txt"

{
    echo "usb_image=e11-ubuntu-usb.img.zst"
    echo "usb_image_sha256=$USB_IMAGE_SHA256"
    echo "usb_image_uncompressed_bytes=$((USB_TOTAL_SECTORS * 512))"
    echo "usb_total_sectors=$USB_TOTAL_SECTORS"
    echo "usb_disk_guid=$USB_DISK_GUID"
    echo "usb_boot_start_lba=$USB_BOOT_START"
    echo "usb_boot_mib=$BOOT_MIB"
    echo "usb_root_start_lba=$USB_ROOT_START"
    echo "usb_root_mib=$USB_ROOT_MIB"
    echo "usb_partuuid_boot=$USB_PARTUUID_BOOT"
    echo "usb_partuuid_root=$USB_PARTUUID_ROOT"
    echo "usb_fs_uuid_boot=$USB_FS_UUID_BOOT"
    echo "usb_fs_uuid_root=$USB_FS_UUID_ROOT"
    echo "usb_root_label=$USB_ROOT_LABEL"
    echo "usb_boot_script=usb-boot.scr (root=UUID=$USB_FS_UUID_ROOT)"
    echo "build_date=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "git_commit=${GITHUB_SHA:-$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)}"
} > "$OUT/usb-image-manifest.txt"

(
    cd "$OUT"
    : > sha256sums.txt
    for f in e11-ubuntu-gpt.bin e11-boot.ext4.zst e11-ubuntu-from32mb.img.zst \
             e11-ubuntu-usb.img.zst usb-boot.cmd usb-boot.scr \
             boot.cmd boot.scr fnEnv.txt "initrd.img-${KVER}" "uInitrd-${KVER}" "e11-kernel-${KVER}.tar.zst"; do
        [ -f "$f" ] && sha256sum "$f" >> sha256sums.txt
    done
)
log "全部产物完成"
ls -lh "$OUT"
