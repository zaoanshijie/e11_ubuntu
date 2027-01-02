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
case ${E11_RKNN:-0} in
0) ;;
1)
RKNN_CROSS="${CROSS_COMPILE:-aarch64-linux-gnu-}"
printf '#include <stdio.h>\n' | "${RKNN_CROSS}gcc" -x c -fsyntax-only - \
    || die "请先安装 gcc-aarch64-linux-gnu 和 libc6-dev-arm64-cross"

;;
*) die "invalid E11_RKNN" ;;
esac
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

if [[ -n ${E11_DEB_CACHE:-} ]]; then
    sudo mkdir -p "$ROOTFS/var/cache/apt/archives"
    sudo cp "$E11_DEB_CACHE"/*.deb "$ROOTFS/var/cache/apt/archives/"
fi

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

# Optional build-only mirror. Never change the installed release's APT source.
if [[ -n ${E11_APT_MIRROR:-} ]]; then
    [[ $E11_APT_MIRROR =~ ^https?://[a-zA-Z0-9./:_-]+$ ]] || die 'Invalid mirror URL'
    if [[ $E11_APT_MIRROR == https:* && ! -s $ROOTFS/etc/ssl/certs/ca-certificates.crt ]]; then
        sudo install -Dm644 /etc/ssl/certs/ca-certificates.crt "$ROOTFS/etc/ssl/certs/ca-certificates.crt"
    fi
    src="$ROOTFS/etc/apt/sources.list.d/ubuntu.sources"
    sudo cp "$src" "$WORK/ubuntu.sources.orig"
    sudo sed -i "s|^URIs: .*|URIs: ${E11_APT_MIRROR%/}/|" "$src"
fi
sudo cp /etc/resolv.conf "$ROOTFS/etc/resolv.conf"

# ---- 注入 overlay 与 chroot 配置脚本 ----
if [ -d "$ROOT/rootfs/overlay" ]; then
    log "复制 rootfs overlay"
    # Never import the builder UID into /etc, /usr or NM keyfiles.
    sudo cp -a --no-preserve=ownership "$ROOT/rootfs/overlay/." "$ROOTFS/"
    while IFS= read -r -d '' rel; do
        [ "$(sudo stat -c '%u:%g' "$ROOTFS/$rel")" = 0:0 ] || die "overlay 非 root 所有: /$rel"
        if [ ! -L "$ROOTFS/$rel" ]; then
            sudo chmod go-w "$ROOTFS/$rel"
        fi
    done < <(find "$ROOT/rootfs/overlay" -mindepth 1 -printf '%P\0')
    sudo chmod go-w "$ROOTFS"
    sudo chmod 0600 "$ROOTFS/etc/NetworkManager/system-connections/e11-eth0.nmconnection"
    sudo install -D -o root -g root -m 0755 "$ROOT/tools/e11_mac_audit.py" "$ROOTFS/usr/local/sbin/e11-mac-audit"
fi
sudo cp "$ROOT/rootfs/setup-rootfs.sh" "$ROOTFS/tmp/setup-rootfs.sh"
sudo chmod 0755 "$ROOTFS/tmp/setup-rootfs.sh"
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
if [[ -n ${E11_APT_MIRROR:-} ]]; then
    sudo cp "$WORK/ubuntu.sources.orig" "$src"
    sudo rm -f "$ROOTFS/var/lib/apt/lists/"*_Packages* "$ROOTFS/var/lib/apt/lists/"*_InRelease
fi

cleanup
trap - EXIT

if [[ ${E11_RKNN:-0} == 1 ]]; then
# ---- NPU 用户态：librknnrt 2.5.0 + rknn_api.h + rknn_bench ----
# 运行库/头文件来自 drivers/npu/rknn/（入库，SHA256 固定）；rknn_bench 交叉编译后安装。
log "安装 RKNN 运行时（librknnrt 2.5.0）与 rknn_bench"
RKNN_DIR="$ROOT/drivers/npu/rknn"
RKNN_SO="$RKNN_DIR/librknnrt-2.5.0-aarch64.so"
RKNN_SHA256="4b6cc575bedf8952b13db4b1190fa3b3d2ac213f00be774ff6ccd19d651970c0"
[ -s "$RKNN_SO" ] || die "缺少 $RKNN_SO"
echo "$RKNN_SHA256  $RKNN_SO" | sha256sum -c - || die "librknnrt 2.5.0 SHA256 校验失败"
[ -s "$RKNN_DIR/rknn_bench.c" ] && [ -s "$RKNN_DIR/include/rknn_api.h" ] || die "缺少 drivers/npu/rknn 源码/头文件"
sudo install -D -m 0644 "$RKNN_SO" "$ROOTFS/usr/lib/librknnrt.so"
sudo install -D -m 0644 "$RKNN_DIR/include/rknn_api.h" "$ROOTFS/usr/include/rknn_api.h"
# librknnrt.so 依赖 libstdc++.so.6，但仅装 gcc-aarch64-linux-gnu 的构建机可能没有 aarch64 libstdc++；
# --allow-shlib-undefined 放行共享库内部未解析符号（运行时由设备 /usr/lib/libstdc++.so.6 提供）
"${RKNN_CROSS}gcc" -O2 -Wall -Wextra -I"$RKNN_DIR/include" "$RKNN_DIR/rknn_bench.c" \
    -L"$RKNN_DIR" -l:librknnrt-2.5.0-aarch64.so -Wl,--allow-shlib-undefined \
    -o "$WORK/rknn_bench"
sudo install -D -m 0755 "$WORK/rknn_bench" "$ROOTFS/usr/local/bin/rknn_bench"
# overlay 中的开机自动加载配置（rknpu.ko 由 build-image.sh 注入到 extra/）
[ -f "$ROOTFS/etc/modules-load.d/rknpu.conf" ] || die "缺少 overlay /etc/modules-load.d/rknpu.conf"
grep -qx 'rknpu' "$ROOTFS/etc/modules-load.d/rknpu.conf" || die "rknpu.conf 内容异常"
for f in usr/lib/librknnrt.so usr/include/rknn_api.h usr/local/bin/rknn_bench etc/modules-load.d/rknpu.conf; do
    sudo test -s "$ROOTFS/$f" || die "NPU 用户态文件缺失: /$f"
done
log "RKNN 安装完成: /usr/lib/librknnrt.so ($RKNN_SHA256), /usr/local/bin/rknn_bench, /usr/include/rknn_api.h"

fi
# SSH host keys belong to a single installation, never to a release image.
sudo rm -f "$ROOTFS"/etc/ssh/ssh_host_*_key{,.pub}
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
    if [[ ${E11_RKNN:-0} == 1 ]]; then
    echo "rknn_runtime=librknnrt-2.5.0-aarch64.so -> /usr/lib/librknnrt.so"
    echo "rknn_runtime_sha256=$RKNN_SHA256"
    echo "rknn_bench=/usr/local/bin/rknn_bench"
    else
        echo "rknn_runtime=omitted"
    fi
    echo "rknpu_autoload=/etc/modules-load.d/rknpu.conf"
    echo "package_count=$(wc -l < "$WORK/rootfs-packages.txt")"
    echo "--- installed packages ---"
    cat "$WORK/rootfs-packages.txt"
} > "$OUT/rootfs-manifest.txt"

log "完成: $(stat -c%s "$OUT/ubuntu-rootfs.tar.zst") bytes"
