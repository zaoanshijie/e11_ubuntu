#!/usr/bin/env bash
# 构建 E11 主线 6.18 内核与 DTB。
#
# 用法:
#   scripts/build-kernel.sh dtb    # 仅校验/编译 rk3566-e11.dtb（快，用于 DTS 迭代）
#   scripts/build-kernel.sh full   # 编译 Image + DTB + modules，并打包 out/e11-kernel-<ver>.tar.zst
#
# 环境变量:
#   KERNEL_REF   ophub/linux-6.18.y 的 commit（默认固定到已验证的 6.18.70 提交）
#   KERNEL_SRC   已有源码树路径（可选；设置后跳过下载/解压，仍会复制 DTS 与合并配置）
#   OUT          输出目录（默认 <repo>/out）
#   WORK         工作目录（默认 <repo>/.work/kernel）
#   E11_WIFI_REPO 本地 rtl8822cs-driver Git 仓库，full 构建可选
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${1:-full}"
KERNEL_REPO="${KERNEL_REPO:-https://github.com/ophub/linux-6.18.y.git}"
KERNEL_REF="${KERNEL_REF:-0c57f6dbefdd68d9fcef7ef2818e335d24b2fd99}"
OUT="${OUT:-$ROOT/out}"
WORK="${WORK:-$ROOT/.work/kernel}"

export ARCH=arm64
export CROSS_COMPILE="${CROSS_COMPILE:-aarch64-linux-gnu-}"

log() { echo "[build-kernel] $*"; }
die() { echo "[build-kernel] ERROR: $*" >&2; exit 1; }

if [[ $MODE == full && -n ${E11_WIFI_REPO:-} ]]; then
    E11_WIFI_REPO=$(realpath -e "$E11_WIFI_REPO")
    export E11_WIFI_REPO
fi

command -v "${CROSS_COMPILE}gcc" >/dev/null || die "缺少交叉编译器 ${CROSS_COMPILE}gcc（Debian/Ubuntu: gcc-aarch64-linux-gnu）"
command -v dtc >/dev/null || die "缺少 dtc（device-tree-compiler）"

mkdir -p "$OUT" "$WORK"

TARBALL="$WORK/linux-6.18.y-$KERNEL_REF.tar.gz"
if [ -n "${KERNEL_SRC:-}" ]; then
    SRC="$KERNEL_SRC"
    [ -f "$SRC/Makefile" ] || die "KERNEL_SRC=$SRC 不是内核源码树"
else
    SRC="$WORK/src"
    if [ ! -s "$TARBALL" ]; then
        log "下载 ophub/linux-6.18.y @ $KERNEL_REF"
        rm -f "$TARBALL"
        if ! curl -fL --retry 5 --retry-delay 5 --connect-timeout 30 \
            -o "$TARBALL.part" \
            "https://github.com/ophub/linux-6.18.y/archive/${KERNEL_REF}.tar.gz"; then
            log "archive 下载失败，回退到 git clone"
            rm -rf "$SRC" "$TARBALL.part"
            git clone --depth 1 "$KERNEL_REPO" "$SRC"
        else
            mv "$TARBALL.part" "$TARBALL"
        fi
    fi
    if [ ! -f "$SRC/Makefile" ]; then
        log "解压内核源码到 $SRC"
        rm -rf "$SRC" "$WORK/extract"
        mkdir -p "$WORK/extract"
        tar -xzf "$TARBALL" -C "$WORK/extract" --strip-components=1
        mv "$WORK/extract" "$SRC"
    fi
fi

cd "$SRC"
for fix in phy-pm bt-pio; do
    file="$ROOT/scripts/e11-$fix.patch"
    if patch -p1 --batch --forward --fuzz=0 --dry-run < "$file"; then
        patch -p1 --batch --forward --fuzz=0 < "$file"
    else
        patch -p1 --force --reverse --fuzz=0 --dry-run < "$file"
    fi
done
KVER="$(make -s ARCH=arm64 kernelversion)"
log "内核源码树: $SRC，版本: $KVER"
[ "$KVER" = "6.18.70" ] || log "注意: 内核版本不是已验证的 6.18.70，模块与文档需同步更新"

# ---- 1. 放入 E11 DTS 并注册到 rockchip Makefile ----
# Opt in only: changing the alias can change DHCP leases and break remote access.
e11_dts=arch/arm64/boot/dts/rockchip/rk3566-e11.dts
cp "$ROOT/dts/rk3566-e11.dts" "$e11_dts"
case "${E11_LAN_ALIAS:-ethernet0}" in
    ethernet0) ;;
    ethernet1)
        [ "$(grep -Fc 'ethernet0 = &gmac1;' "$e11_dts")" = 1 ] || die "GMAC1 alias mismatch"
        sed -i 's/ethernet0 = \&gmac1;/ethernet1 = \&gmac1;/' "$e11_dts"
        ;;
    *) die "E11_LAN_ALIAS must be ethernet0 or ethernet1" ;;
esac
if ! grep -q "rk3566-e11.dtb" arch/arm64/boot/dts/rockchip/Makefile; then
    sed -i '/rk3566-cx3566-z\.dtb/a dtb-$(CONFIG_ARCH_ROCKCHIP) += rk3566-e11.dtb' \
        arch/arm64/boot/dts/rockchip/Makefile
fi
grep -n "rk3566-e11" arch/arm64/boot/dts/rockchip/Makefile

# ---- 2. arm64 defconfig + E11 配置片段 ----
log "生成 .config（arm64 defconfig + configs/e11.config）"
make ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" defconfig >/dev/null
scripts/kconfig/merge_config.sh -m .config "$ROOT/configs/e11.config" >/dev/null
make ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" olddefconfig >/dev/null

grep -q '^CONFIG_CMA_SIZE_MBYTES=256$' .config || die "CONFIG_CMA_SIZE_MBYTES=256 未生效"
grep -q '^CONFIG_MAXIO_PHY=y$' .config || log "警告: CONFIG_MAXIO_PHY 未生效（检查 gmac PHY 配置）"
cp .config "$OUT/e11-kernel.config"

# kernelrelease requires generated configuration on a fresh 6.18 tree.
make -s ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" syncconfig
KREL="$(make -s ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" kernelrelease)"
log "kernelrelease: $KREL"
[ "$KREL" = "$KVER" ] || die "kernelrelease mismatch: $KREL vs $KVER"

# ---- 3. 编译 DTB ----
log "编译 rk3566-e11.dtb"
make -j"$(nproc)" ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" rockchip/rk3566-e11.dtb
e11_dtb=${e11_dts%.dts}.dtb
alias_name=${E11_LAN_ALIAS:-ethernet0}
[ "$(fdtget "$e11_dtb" /aliases "$alias_name")" = /ethernet@fe010000 ] || die "GMAC1 alias path mismatch"
[ "$(fdtget -p "$e11_dtb" /aliases | grep '^ethernet')" = "$alias_name" ] || die "ambiguous Ethernet aliases"
log "E11 GMAC1 alias: $alias_name"
cp "$e11_dtb" "$OUT/rk3566-e11.dtb"
dtc -I dtb -O dts -o "$OUT/rk3566-e11.roundtrip.dts" "$OUT/rk3566-e11.dtb" \
    2> "$OUT/dtc-warnings.txt" || die "DTB 反编译失败"
if [ -s "$OUT/dtc-warnings.txt" ]; then
    log "dtc 反编译告警:"
    cat "$OUT/dtc-warnings.txt"
fi
log "DTB 校验通过: $(stat -c%s "$OUT/rk3566-e11.dtb") bytes"

if [ "$MODE" = "dtb" ]; then
    echo "$KVER" > "$OUT/kernel-version.txt"
    log "dtb-only 模式完成"
    exit 0
fi

# ---- 4. 编译 Image + modules ----
log "编译 Image 与 modules（-j$(nproc)）"
make -j"$(nproc)" ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" Image modules

# ---- 4.5 编译树外 NPU 模块 rknpu（drivers/npu/rknpu，rknpu 0.9.8）----
# 必须在 make Image modules 之后（此时 Module.symvers 已生成，符号可正确解析）。
# MO= 把全部构建产物放到 .work/ 下，不污染仓库源码目录。
NPU_SRC="$ROOT/drivers/npu/rknpu"
NPU_BUILD="$WORK/rknpu-build"
[ -f "$NPU_SRC/Kbuild" ] || die "缺少树外模块 $NPU_SRC/Kbuild"
log "编译树外模块 rknpu（rknpu 0.9.8，M=$NPU_SRC）"
rm -rf "$NPU_BUILD"
make -j"$(nproc)" ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" \
    M="$NPU_SRC" MO="$NPU_BUILD" modules
[ -s "$NPU_BUILD/rknpu.ko" ] || die "rknpu.ko 未生成（$NPU_BUILD/rknpu.ko）"
# 校验版本/许可/vermagic，防止加载到不匹配的内核
if command -v modinfo >/dev/null 2>&1; then
    NPU_MOD_VERSION="$(modinfo -F version "$NPU_BUILD/rknpu.ko")"
    NPU_MOD_LICENSE="$(modinfo -F license "$NPU_BUILD/rknpu.ko")"
    NPU_MOD_VERMAGIC="$(modinfo -F vermagic "$NPU_BUILD/rknpu.ko")"
else
    NPU_MOD_VERSION="$(strings "$NPU_BUILD/rknpu.ko" | sed -n 's/^version=//p' | head -1)"
    NPU_MOD_LICENSE="$(strings "$NPU_BUILD/rknpu.ko" | sed -n 's/^license=//p' | head -1)"
    NPU_MOD_VERMAGIC="$(strings "$NPU_BUILD/rknpu.ko" | sed -n 's/^vermagic=//p' | head -1)"
fi
[ "$NPU_MOD_VERSION" = "0.9.8" ] || die "rknpu.ko 版本异常: '$NPU_MOD_VERSION'（期望 0.9.8）"
[ "$NPU_MOD_LICENSE" = "GPL v2" ] || die "rknpu.ko 许可异常: '$NPU_MOD_LICENSE'"
[ "${NPU_MOD_VERMAGIC%% *}" = "$KREL" ] || die "rknpu.ko vermagic 不匹配: '$NPU_MOD_VERMAGIC'（期望内核 $KREL）"
log "rknpu.ko 校验通过: version=$NPU_MOD_VERSION license=$NPU_MOD_LICENSE vermagic=$NPU_MOD_VERMAGIC"

STAGE="$OUT/e11-kernel/$KVER"
rm -rf "$OUT/e11-kernel"
mkdir -p "$STAGE/modules"
cp arch/arm64/boot/Image "$STAGE/Image"
cp System.map "$STAGE/System.map"
cp .config "$STAGE/config"
cp arch/arm64/boot/dts/rockchip/rk3566-e11.dtb "$STAGE/rk3566-e11.dtb"
echo "$KVER" > "$STAGE/kernel-version.txt"

log "安装模块到 staging"
# DEPMOD=true：跳过 staging 阶段的 depmod（目标 rootfs 中再执行），
# 避免与 E11 无关的模块依赖环让 modules_install 提前失败
make ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" \
    INSTALL_MOD_PATH="$STAGE/modules" DEPMOD=true modules_install >/dev/null
# 去掉指向构建目录的绝对符号链接，避免打包后悬空
rm -f "$STAGE/modules/lib/modules/$KVER/build" \
      "$STAGE/modules/lib/modules/$KVER/source" \
      "$STAGE/modules/lib/modules/$KVER"/modules.*.bin 2>/dev/null || true
(cd "$STAGE" && find . -type l -name '*.ko' -delete)

# 树外 NPU 模块放入 staging 的 extra/ 目录（image job 的 depmod 会写入 modules.dep，
# rootfs 通过 /etc/modules-load.d/rknpu.conf 开机加载），并单独输出 out/rknpu.ko 便于系统内更新
mkdir -p "$STAGE/modules/lib/modules/$KVER/extra"
cp "$NPU_BUILD/rknpu.ko" "$STAGE/modules/lib/modules/$KVER/extra/rknpu.ko"
cp "$NPU_BUILD/rknpu.ko" "$OUT/rknpu.ko"
[ -s "$STAGE/modules/lib/modules/$KVER/extra/rknpu.ko" ] || die "rknpu.ko 注入 staging 失败"

if [[ -n ${E11_WIFI_REPO:-} ]]; then
    log "构建固定版本 88x2es"
    bash "$ROOT/scripts/build-wifi-local.sh" "$PWD" "$STAGE/modules/lib/modules/$KVER/extra/88x2es.ko"
fi

if [[ ${E11_LAN_ALIAS:-ethernet0} == ethernet0 ]]; then
    KDIR="$PWD" bash "$ROOT/scripts/build-extras.sh" "$STAGE"
fi

log "打包 out/e11-kernel-$KVER.tar.zst"
tar --sort=name --owner=0 --group=0 --numeric-owner \
    --use-compress-program="zstd -T0 -3" \
    -cf "$OUT/e11-kernel-$KVER.tar.zst" -C "$STAGE" .
echo "$KVER" > "$OUT/kernel-version.txt"
(
    cd "$OUT"
    sha256sum "e11-kernel-$KVER.tar.zst" "rk3566-e11.dtb" "rk3566-e11.roundtrip.dts" "rknpu.ko" \
        > "e11-kernel-$KVER.sha256"
)
log "完成: Image=$(stat -c%s "$STAGE/Image") bytes, modules=$(find "$STAGE/modules" -name '*.ko' | wc -l) 个（含 rknpu.ko）"
log "产物: $OUT/e11-kernel-$KVER.tar.zst, $OUT/rknpu.ko"
