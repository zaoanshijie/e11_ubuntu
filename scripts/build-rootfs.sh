#!/usr/bin/env bash
# 以 Ubuntu Base 24.04.5 arm64 为底制作 E11 rootfs（chroot + qemu-user-static）。
#
# 输出: out/ubuntu-rootfs.tar.zst 与 out/rootfs-manifest.txt
# 说明: 本脚本不包含内核模块；内核模块与 initramfs 在 scripts/build-image.sh 中注入。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT:-$ROOT/out}"
WORK="${WORK:-$ROOT/.work/rootfs}"
UBUNTU_TARBALL="${UBUNTU_TARBALL:-ubuntu-base-24.04.5-base-arm64.tar.gz}"
UBUNTU_URL="${UBUNTU_URL:-https://cdimage.ubuntu.com/ubuntu-base/releases/24.04/release/$UBUNTU_TARBALL}"
UBUNTU_SHA256="${UBUNTU_SHA256:-a91d5a93010193712d346d761372b7c9db6dfcf093893161c64ca107f05914f2}"

log() { echo "[build-rootfs] $*"; }
die() { echo "[build-rootfs] ERROR: $*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "请以普通用户运行，脚本内部按需使用 sudo"
command -v sudo >/dev/null || die "需要 sudo"
command -v qemu-aarch64-static >/dev/null || die "缺少 qemu-aarch64-static（qemu-user-static）"

mkdir -p "$OUT" "$WORK"
TARBALL="$WORK/$UBUNTU_TARBALL"
if [ ! -s "$TARBALL" ]; then
    log "下载 $UBUNTU_URL"
    rm -f "$TARBALL.part"
    curl -fL --retry 5 --retry-delay 5 --connect-timeout 30 -o "$TARBALL.part" "$UBUNTU_URL"
    mv "$TARBALL.part" "$TARBALL"
fi
echo "$UBUNTU_SHA256  $TARBALL" | sha256sum -c - || die "Ubuntu Base SHA256 校验失败"

ROOTFS="$WORK/rootfs"
log "解压 Ubuntu Base 到 $ROOTFS"
sudo rm -rf "$ROOTFS"
sudo mkdir -p "$ROOTFS"
sudo tar -xpf "$TARBALL" -C "$ROOTFS" --numeric-owner

# ---- apt 源（ports.ubuntu.com）----
sudo tee "$ROOTFS/etc/apt/sources.list.d/ubuntu.sources" >/dev/null <<'EOF'
Types: deb
URIs: http://ports.ubuntu.com/ubuntu-ports/
Suites: noble noble-updates noble-backports
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
[ -f "$ROOTFS/usr/share/keyrings/ubuntu-archive-keyring.gpg" ] \
    || log "警告: ubuntu-archive-keyring.gpg 不存在，apt 可能无法校验签名"

sudo cp /etc/resolv.conf "$ROOTFS/etc/resolv.conf"

# ---- 注入 overlay 与 chroot 配置脚本 ----
if [ -d "$ROOT/rootfs/overlay" ]; then
    log "复制 rootfs overlay"
    sudo cp -a "$ROOT/rootfs/overlay/." "$ROOTFS/"
fi
sudo cp "$ROOT/rootfs/setup-rootfs.sh" "$ROOTFS/tmp/setup-rootfs.sh"
sudo chmod 0755 "$ROOTFS/tmp/setup-rootfs.sh"
sudo cp "$(command -v qemu-aarch64-static)" "$ROOTFS/usr/bin/qemu-aarch64-static"

cleanup() {
    set +e
    sudo umount "$ROOTFS/dev/pts" 2>/dev/null
    sudo umount "$ROOTFS/dev" 2>/dev/null
    sudo umount "$ROOTFS/proc" 2>/dev/null
    sudo umount "$ROOTFS/sys" 2>/dev/null
}
trap cleanup EXIT

# 确认 arm64 binfmt 已注册（qemu-user-static 正常安装后由 systemd-binfmt 注册）
if [ ! -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]; then
    sudo systemctl restart systemd-binfmt 2>/dev/null || true
fi
if [ ! -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]; then
    sudo update-binfmts --enable qemu-aarch64 2>/dev/null || true
fi
[ -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ] || die "未注册 qemu-aarch64 binfmt，无法在 chroot 运行 arm64 程序"

log "挂载伪文件系统并执行 chroot 配置"
sudo mount --bind /dev "$ROOTFS/dev"
sudo mount --bind /dev/pts "$ROOTFS/dev/pts"
sudo mount -t proc proc "$ROOTFS/proc"
sudo mount -t sysfs sysfs "$ROOTFS/sys"

sudo chroot "$ROOTFS" /usr/bin/qemu-aarch64-static /bin/bash /tmp/setup-rootfs.sh
sudo cp "$ROOTFS/tmp/rootfs-packages.txt" "$WORK/rootfs-packages.txt"

cleanup
trap - EXIT

# ---- 清理构建期文件 ----
sudo rm -f "$ROOTFS/usr/bin/qemu-aarch64-static" "$ROOTFS/tmp/setup-rootfs.sh"
sudo rm -f "$ROOTFS/etc/resolv.conf"
sudo ln -sfn ../run/systemd/resolve/stub-resolv.conf "$ROOTFS/etc/resolv.conf"
sudo truncate -s 0 "$ROOTFS/etc/machine-id"
sudo rm -rf "$ROOTFS/tmp/"* "$ROOTFS/var/cache/apt/archives/"*.deb 2>/dev/null || true

log "打包 out/ubuntu-rootfs.tar.zst"
sudo tar --numeric-owner --xattrs --acls -C "$ROOTFS" -cf - . \
    | zstd -T0 -3 -q -o "$OUT/ubuntu-rootfs.tar.zst"

{
    echo "ubuntu_base=$UBUNTU_TARBALL"
    echo "ubuntu_sha256=$UBUNTU_SHA256"
    echo "build_date=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "rootfs_archive=ubuntu-rootfs.tar.zst"
    echo "rootfs_sha256=$(sha256sum "$OUT/ubuntu-rootfs.tar.zst" | awk '{print $1}')"
    echo "package_count=$(wc -l < "$WORK/rootfs-packages.txt")"
    echo "--- installed packages ---"
    cat "$WORK/rootfs-packages.txt"
} > "$OUT/rootfs-manifest.txt"

log "完成: $(stat -c%s "$OUT/ubuntu-rootfs.tar.zst") bytes"
