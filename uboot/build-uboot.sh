#!/usr/bin/env bash
# 从公开源码重建 AIUniBOX E11 的成品引导区（U-Boot 2017.09 vendor 线）
#
# 依据实机 U-Boot 日志与成品镜像分析（images/cx3566z_boot_0x40_to_32mb.bin）：
#   - U-Boot 2017.09-g1ffc68640a1-220414，FIT config `rk3568-radxa-e25`
#     （Model: Radxa E25 Carrier Board），SPL/DDR v1.21-2d653b3476（1056MHz），BL31 v1.44
# 对应公开源码：
#   - radxa/u-boot（vendor 2017.09 分支，configs/radxa-e25-rk3568_defconfig）
#   - rockchip-linux/rkbin（DDR v1.21 + BL31 v1.44）
#
# 本脚本只做本地/CI 构建，不连接、不写入任何设备。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT:-$ROOT/out}"
WORK="${WORK:-$ROOT/.work/uboot}"
UBOOT_COMMIT="${UBOOT_COMMIT:-cdbe95ed2fac1255bcc8ea8bf29ab58f3912174e}"
RKBIN_COMMIT="${RKBIN_COMMIT:-a8008bfe3c9296f6e44d5aa221e865e450ed921d}"
CROSS_COMPILE="${CROSS_COMPILE:-/usr/bin/aarch64-linux-gnu-}"
UBOOT_DEFCONFIG="${UBOOT_DEFCONFIG:-radxa-e25-rk3568}"
DDR_BIN="rk3566_ddr_1056MHz_v1.21.bin"
BL31_ELF="rk3568_bl31_v1.44.elf"
# E11 网络日志镜像（UDP 组播 239.255.77.77:47777）：默认关闭，设 E11_NETLOG=1 启用
E11_NETLOG="${E11_NETLOG:-0}"

log() { echo "[build-uboot] $*"; }
die() { echo "[build-uboot] ERROR: $*" >&2; exit 1; }

for tool in "${CROSS_COMPILE}gcc" "${CROSS_COMPILE}nm" git curl tar python3 sed patch; do
    command -v "$tool" >/dev/null 2>&1 || die "缺少构建工具: $tool"
done

case ${E11_DEBUG_BOOT:-usb} in
    usb) targets='usb0 mmc1 mmc0' ;;
    emmc)
        [[ -z ${CI:-}${GITHUB_ACTIONS:-} ]] || die 'debug boot forbidden in CI'
        targets='mmc0 usb0 mmc1'
        OUT="$ROOT/.work/debug-fit"
        ;;
    *) die 'E11_DEBUG_BOOT must be usb or emmc' ;;
esac
mkdir -p "$OUT"
rm -rf "$WORK"
mkdir -p "$WORK"

if [[ -n ${E11_CACHE:-} && -s $E11_CACHE/$UBOOT_COMMIT.tar.gz ]]; then
    cp "$E11_CACHE/$UBOOT_COMMIT.tar.gz" "$WORK/u-boot.tar.gz"
else
log "下载 radxa/u-boot @ ${UBOOT_COMMIT}"
curl -fsSL --retry 5 --retry-delay 3 -o "$WORK/u-boot.tar.gz" \
    "https://github.com/radxa/u-boot/archive/${UBOOT_COMMIT}.tar.gz"
fi
tar -xzf "$WORK/u-boot.tar.gz" -C "$WORK"
SRC_DIR="$WORK/u-boot-${UBOOT_COMMIT}"
[ -d "$SRC_DIR" ] || SRC_DIR="$(find "$WORK" -maxdepth 1 -type d -name 'u-boot-*' | head -n 1)"
[ -d "$SRC_DIR" ] || die "解压 U-Boot 源码失败"
mv "$SRC_DIR" "$WORK/u-boot"

if [[ -n ${E11_CACHE:-} && -s $E11_CACHE/$RKBIN_COMMIT.tar.gz ]]; then
    mkdir "$WORK/rkbin"
    tar xzf "$E11_CACHE/$RKBIN_COMMIT.tar.gz" -C "$WORK/rkbin" --strip-components=1 "rkbin-$RKBIN_COMMIT"
else
log "稀疏拉取 rockchip-linux/rkbin @ ${RKBIN_COMMIT}"
git clone -q --filter=blob:none --no-checkout --depth 1 \
    https://github.com/rockchip-linux/rkbin.git "$WORK/rkbin"
git -C "$WORK/rkbin" fetch -q --depth 1 origin "$RKBIN_COMMIT"
git -C "$WORK/rkbin" sparse-checkout init --cone
git -C "$WORK/rkbin" sparse-checkout set bin/rk35 RKBOOT RKTRUST tools
git -C "$WORK/rkbin" checkout -q FETCH_HEAD
fi

[ -f "$WORK/rkbin/bin/rk35/${DDR_BIN}" ] || die "rkbin 缺少 ${DDR_BIN}"
[ -f "$WORK/rkbin/bin/rk35/${BL31_ELF}" ] || die "rkbin 缺少 ${BL31_ELF}"
grep -q "${BL31_ELF}" "$WORK/rkbin/RKTRUST/RK3568TRUST.ini" \
    || die "RK3568TRUST.ini 未指向 ${BL31_ELF}"

# 1) vendor 2017.09 的打包脚本仍硬编码 python2；decode_bl31.py 本身可在 python3 下运行
sed -i 's/PYTHON=python2/PYTHON=python3/g' "$WORK/u-boot/make.sh"
sed -i '1s/python2/python3/' "$WORK/u-boot/arch/arm/mach-rockchip/decode_bl31.py"
# make.sh 只检查 `which python2`；提供指向 python3 的垫片即可满足检查
mkdir -p "$WORK/bin"
ln -sf "$(command -v python3)" "$WORK/bin/python2"
export PATH="$WORK/bin:$PATH"

# 2) E25 默认 load 表使用 rk3568_ddr_1560MHz_v1.21.bin；E11 实测为 LPDDR4 1056MHz（2GB），
#    成品 SPL 内为 rk3566_ddr_1056MHz_v1.21.bin（DDR 2d653b3476 / v1.21）
sed -i "s/rk3568_ddr_1560MHz_v1.21.bin/${DDR_BIN}/g" \
    "$WORK/rkbin/RKBOOT/RK3568MINIALL.ini"
grep -q "FlashData=bin/rk35/${DDR_BIN}" "$WORK/rkbin/RKBOOT/RK3568MINIALL.ini" \
    || die "RK3568MINIALL.ini 未切换到 ${DDR_BIN}"

cd "$WORK/u-boot"
# E11 网络日志：串口控制台输出镜像到 UDP 组播 239.255.77.77:47777。
# 同时把 gmac1 从 Radxa CM3I/E25 的配置改成 E11 实际值（GPIO4_C2 复位、m0 引脚组、RGMII 延时）
log "应用 E11 netlog 配置（默认关闭）、E11 GMAC DTS 与 boot.scr 兼容修复"
cp "$ROOT/uboot/netlog/e11_netlog.c" drivers/misc/e11_netlog.c
mkdir -p include
cp "$ROOT/uboot/netlog/e11_netlog.h" include/e11_netlog.h
patch -p1 --forward < "$ROOT/uboot/netlog/netlog.patch" \
    || die "netlog 补丁应用失败（radxa/u-boot commit 可能已变化）"
if [ "$E11_NETLOG" = "1" ]; then
    sed -i 's/^# CONFIG_E11_NETLOG is not set$/CONFIG_E11_NETLOG=y/' "configs/${UBOOT_DEFCONFIG}_defconfig"
    grep -q '^CONFIG_E11_NETLOG=y$' "configs/${UBOOT_DEFCONFIG}_defconfig" \
        || die "无法在 defconfig 中启用 CONFIG_E11_NETLOG"
    log "E11_NETLOG=1：已启用网络日志镜像（运行期仍需保存 env e11netlog=1）"
else
    grep -q '^# CONFIG_E11_NETLOG is not set$' "configs/${UBOOT_DEFCONFIG}_defconfig" \
        || die "CONFIG_E11_NETLOG 应默认关闭（检查 netlog.patch）"
    log "E11_NETLOG=0：网络日志镜像默认关闭"
fi
grep -q 'while (\*data != IMAGE_PARAM_INVAL && \*data != 0)' cmd/source.c \
    || die "cmd/source.c 脚本长度表兼容补丁未应用（现代 mkimage 生成的 boot.scr 会解析失败）"
log "应用 U 盘优先启动（仅 usb0 mmc1 mmc0，无网络/其他回退）与 E11 USB 供电补丁（usbboot.patch）"
patch -p1 --forward < "$ROOT/uboot/usbboot/usbboot.patch" \
    || die "usbboot 补丁应用失败（radxa/u-boot commit 可能已变化）"
# Override only the compiled environment; keep the three bootcmd_* definitions.
if [[ ${E11_DEBUG_BOOT:-usb} == emmc ]]; then
    sed -i 's/"boot_targets=" BOOT_TARGET_DEVICES(BOOTENV_DEV_NAME)/"boot_targets=mmc0 usb0 mmc1"/' include/config_distro_bootcmd.h
fi
patch -p1 --forward --fuzz=0 < "$ROOT/uboot/usbboot/e11-phy.patch" || die "E11 USB3 PHY patch failed"
targets_block="$(sed -n '/^#define BOOT_TARGET_DEVICES/,/^$/p' include/configs/rockchip-common.h)"
case "$targets_block" in
    *BOOT_TARGET_USB*BOOT_TARGET_MMC*) ;;
    *) die "BOOT_TARGET_DEVICES 未按 usb -> mmc 配置" ;;
esac
case "$targets_block" in
    *BOOT_TARGET_PXE*|*BOOT_TARGET_DHCP*|*BOOT_TARGET_NVME*|*BOOT_TARGET_MTD*|*BOOT_TARGET_RKNAND*)
        die "BOOT_TARGET_DEVICES 仍含网络/其它回退目标（会卡在 PHY 超时循环）" ;;
esac
log "应用按键启动模式补丁（音量+ -> Loader，音量- -> Maskrom/rbrom）（keymode.patch）"
patch -p1 --forward < "$ROOT/uboot/keymode/keymode.patch" \
    || die "keymode 补丁应用失败（radxa/u-boot commit 可能已变化）"
grep -q 'volumedown-key' arch/arm/dts/rk3568-radxa-e25.dts \
    || die "keymode: E25 DTS 未添加 volumedown-key 节点"
grep -q 'KEY_VOLUMEDOWN' arch/arm/mach-rockchip/boot_rkimg.c \
    || die "keymode: setup_download_mode() 未加入音量-进 Maskrom 逻辑"
log "按键模式已配置：音量+ -> Loader（Rockusb）；音量- -> Maskrom（rbrom）"
log "应用启动日志清理补丁（ethaddr 来源、DWC3 maximum-speed、可选 vsel-gpios）（bootfix.patch）"
patch -p1 --forward < "$ROOT/uboot/bootfix/bootfix.patch" \
    || die "bootfix 补丁应用失败（radxa/u-boot commit 可能已变化）"
grep -q 'maximum-speed = "super-speed"' arch/arm/dts/rk3568.dtsi \
    || die "bootfix: rk3568.dtsi 的 DWC3 未添加 maximum-speed"
grep -q '#ifndef CONFIG_ROCKCHIP_SET_ETHADDR' arch/arm/mach-rockchip/board.c \
    || die "bootfix: misc_init_r() 未跳过重复的 CPUID 散列 MAC 设置"
grep -q 'ret && ret != -ENOENT' drivers/power/regulator/fan53555_regulator.c \
    || die "bootfix: fan53555 可选 vsel-gpios 仍按错误打印"
if grep -q 'vsel-gpios- not found' drivers/power/regulator/fan53555_regulator.c; then
    die "bootfix: fan53555 仍使用旧的 vsel-gpios 错误日志"
fi
log "bootfix 已配置：真实 MAC 由 vendor storage 单次写入；DWC3 super-speed；可选 vsel-gpios 静默"
# vendor Makefile 第 363 行无条件加 -Werror；旧代码在新 GCC 下会有告警，降级为警告继续编译
export KCFLAGS="${KCFLAGS:--Wno-error}"
# Only pair the primary watchdog FIT with its aware SPL, never a legacy loader.
case ${E11_WDT:-0} in
    0) ;;
    1) [[ ${E11_FIXED_SPL:-0} == 1 ]] || die 'E11_WDT requires E11_FIXED_SPL=1'
       patch --batch --forward --fuzz=0 -p1 < "$ROOT/uboot/usbboot/linux-watchdog.patch" ;;
    *) die 'E11_WDT must be 0 or 1' ;;
esac
# Lab only: use the two fixed E11 FIT offsets, never Android A/B selection in SPL.
case "${E11_FIXED_SPL:-0}" in
    0) ;;
    1)
        patch --batch --forward -p1 < "$ROOT/uboot/usbboot/linux-fit-io.patch" || die 'Cannot apply Linux FIT read fallback'
        [[ $targets == 'usb0 mmc1 mmc0' && $E11_NETLOG == 0 ]] || die 'Fixed Linux profile requires USB default and no netlog'
        patch --batch --forward --fuzz=0 -p1 < "$ROOT/tools/dev/once02-uboot.patch"
        sed -i '/"if nvme dev 0; then "/, /"elif mmc dev 1 \&\& rkimgtest/{ /"elif mmc dev 1 \&\& rkimgtest/!d; s/"elif mmc/"if mmc/; }' include/configs/rockchip-common.h
        cfg="configs/${UBOOT_DEFCONFIG}_defconfig"
        for key in CMD_PXE CMD_NFS CMD_TFTPPUT CMD_TFTP_FLASH CMD_NVME NVME CMD_PCI; do
            sed -i -E "/^(# )?CONFIG_${key}(=| )/d" "$cfg"
            printf '\n# CONFIG_%s is not set\n' "$key" >> "$cfg"
        done
        sed -i -E '/^(# )?CONFIG_(SPL_AB|SYS_MMCSD_RAW_MODE_U_BOOT_USE_PARTITION)(=| )/d' "$cfg"
        printf '\n%s\n%s\n' '# CONFIG_SPL_AB is not set' '# CONFIG_SYS_MMCSD_RAW_MODE_U_BOOT_USE_PARTITION is not set' >> "$cfg"
        ;;
    *) die 'E11_FIXED_SPL must be 0 or 1' ;;
esac
log "编译 ${UBOOT_DEFCONFIG}（CROSS_COMPILE=${CROSS_COMPILE}，--spl-new）"
if ! ./make.sh "$UBOOT_DEFCONFIG" "CROSS_COMPILE=${CROSS_COMPILE}" --spl-new >"$WORK/build.log" 2>&1; then
    echo "----- build.log 错误行 -----" >&2
    grep -n -E "error:|Error [0-9]|undefined reference|No rule|not found" "$WORK/build.log" | tail -n 40 >&2 || true
    echo "----- build.log 末尾 -----" >&2
    tail -n 80 "$WORK/build.log" >&2 || true
    die "U-Boot 编译失败，完整日志: $WORK/build.log"
fi
tail -n 25 "$WORK/build.log" || true

# 注意：不要用 `nm u-boot | grep -q`，pipefail 下 grep -q 提前退出会让 nm 收到 SIGPIPE（rc=141）造成误报
"${CROSS_COMPILE}nm" u-boot > "$WORK/u-boot.nm" || die "nm 无法读取 u-boot"
if [ "$E11_NETLOG" = "1" ]; then
    grep -q '^CONFIG_E11_NETLOG=y$' .config || die "CONFIG_E11_NETLOG 未启用（检查 E11_NETLOG=1 / Kconfig）"
    grep -q ' e11_netlog_net_ready$' "$WORK/u-boot.nm" \
        || die "u-boot 未链接 e11_netlog（CONFIG_E11_NETLOG 被静默丢弃？）"
    log "netlog 模块已编译进 u-boot"
else
    if grep -q '^CONFIG_E11_NETLOG=y$' .config; then
        die "默认关闭时 CONFIG_E11_NETLOG 不应为 y"
    fi
    log "netlog 未编译（默认关闭）"
fi

grep -qx CONFIG_ENV_IS_NOWHERE=y .config || die 'Persistent environment forbidden'
grep -aqF "boot_targets=$targets" u-boot || die 'Unexpected boot order'
log "boot_targets=$targets"

# keymode：音量- 进 Maskrom（rbrom）+ U-Boot DTB 中的 volume down 按键节点
grep -aqF 'download key (VOL-) pressed' u-boot \
    || die "u-boot 未包含音量-进 Maskrom 逻辑（keymode.patch 未生效？）"
host=/usbhost/dwc3@fd000000
[ "$(fdtget -t s u-boot.dtb "$host" phy-names)" = 'usb2-phy usb3-phy' ] || die 'USB PHY names missing'
read -r u2 u3 mode extra <<< "$(fdtget -t x u-boot.dtb "$host" phys)"
[ -n "$u2" ] && [ -n "$u3" ] && [ "$mode" = 4 ] && [ -z "$extra" ] && \
    [ "$u3" = "$(fdtget -t x u-boot.dtb /phy@fe830000 phandle)" ] || die 'USB3 PHY link mismatch'
[ "$(fdtget -t s u-boot.dtb /phy@fe830000 status)" = okay ] || die 'ComboPHY1 disabled'
grep -aqF 'E11-USB1: combphy1' u-boot && grep -aqF 'E11-USB1: USB-A' u-boot || die 'E11 USB diagnostics missing'
[ -f u-boot.dtb ] && grep -aqF 'volumedown-key' u-boot.dtb \
    || die "u-boot.dtb 缺少 volumedown-key 节点（keymode.patch 未生效？）"
log "按键模式校验通过：volumeup -> Loader；volumedown -> Maskrom"

# bootfix：真实 MAC 路径由 CONFIG_ROCKCHIP_SET_ETHADDR 接管；DWC3/VSEL 告警修正进入二进制与 DTB
grep -q '^CONFIG_ROCKCHIP_SET_ETHADDR=y$' .config \
    || die "bootfix: CONFIG_ROCKCHIP_SET_ETHADDR 未启用（ethaddr 仍会被 misc_init_r 预先占用）"
grep -aqF 'vsel-gpios not found' u-boot \
    || die "u-boot 未包含 bootfix 的 fan53555 vsel-gpios 日志修正"
[ -f u-boot.dtb ] && grep -aqF 'maximum-speed' u-boot.dtb && grep -aqF 'super-speed' u-boot.dtb \
    || die "u-boot.dtb 缺少 DWC3 maximum-speed/super-speed（bootfix.patch 未生效？）"
log "bootfix 校验通过：ethaddr 交由 vendor storage；DWC3 maximum-speed=super-speed；vsel-gpios 缺失不报错"

# 选择 FIT（u-boot.itb）：成品是 data-offset 布局（数据紧随 FIT 结构，-E 但不带 -p）；
# fit/uboot.itb 是 -E -p 0x1000 的 data-position 布局，与成品不一致
ITS=""
for f in fit/u-boot.its u-boot.its; do
    if [ -f "$f" ]; then ITS="$f"; break; fi
done
if [[ ${E11_FIXED_SPL:-0} == 1 ]]; then
    # Regenerate after vendor packaging: its default ITS omits BL32.
    bl32="$WORK/rkbin/bin/rk35/rk3568_bl32_v2.11.bin"
    [[ $(sha256sum "$bl32" | cut -d' ' -f1) == 6c92ef6a0e6b57ece96861b7fcfb4bc611d12adefecf8115ff45cc14a1bec527 ]] || die 'Unexpected BL32'
    cmp "$bl32" tee.bin
    sed 's/^#gen_bl32_node$/gen_bl32_node/' arch/arm/mach-rockchip/make_fit_atf.sh > arch/arm/mach-rockchip/e11_fit.sh
    srctree=. CROSS_COMPILE="$CROSS_COMPILE" bash arch/arm/mach-rockchip/e11_fit.sh -t 0x08400000 > e11.its
    ITB="$WORK/e11-linux.itb"
    ./tools/mkimage -f e11.its -E "$ITB" > "$WORK/mkimage-its.log"
    python3 "$ROOT/uboot/check-linux-fit.py" "$ITB" "$bl32"
    # Do not export a zero-filled raw image over the device's vendor storage.
    OUT="$OUT/linux-lab"
    mkdir -p "$OUT"
elif [ -n "$ITS" ]; then
    ITB="$WORK/u-boot-inline.itb"
    # mkimage 的 /incbin/ 路径相对 ITS 所在目录解析；复制到源码根（各 .bin 所在处）再生成
    cp "$ITS" ./u-boot.inline.its
    if ! ./tools/mkimage -f ./u-boot.inline.its -E "$ITB" >"$WORK/mkimage-its.log" 2>&1; then
        tail -n 20 "$WORK/mkimage-its.log" >&2 || true
        die "mkimage 重新生成内联 FIT 失败（ITS=$ITS）"
    fi
else
    ITB=""
    for f in u-boot.itb fit/uboot.itb uboot.img; do
        [ -f "$f" ] || continue
        magic="$(head -c 4 "$f" | od -An -tx1 | tr -d ' \n')"
        if [ "$magic" = "d00dfeed" ]; then ITB="$f"; break; fi
    done
fi
[ -n "$ITB" ] || die "未找到 FIT 格式的 u-boot.itb / uboot.img"

if [[ ${E11_DEBUG_BOOT:-usb} == emmc ]]; then
    grep -aqF "boot_targets=$targets" "$ITB" || die 'Wrong debug FIT'
    python3 "$ROOT/tools/dev/e11-fit.py" "$ITB"
    install -m644 "$ITB" "$OUT/u-boot-emmc.itb"
    log "DEBUG ONLY: $OUT/u-boot-emmc.itb (persistent until replaced)"
    exit 0
fi

# boot_merger 产出的 rk356x_spl_loader_*.bin 是升级工具格式，不是 eMMC 0x40 处的 RKNS idblock；
# 直接用 U-Boot 自带的 mkimage -T rksd 生成 DDR + SPL 的 RKNS idblock（与成品 idbloader 同格式）
[ -s spl/u-boot-spl.bin ] || die "缺少 spl/u-boot-spl.bin"
if [ "${E11_FIXED_SPL:-0}" = 1 ]; then
    for expected in '# CONFIG_SPL_AB is not set' '# CONFIG_SYS_MMCSD_RAW_MODE_U_BOOT_USE_PARTITION is not set' \
        CONFIG_SYS_MMCSD_RAW_MODE_U_BOOT_USE_SECTOR=y CONFIG_SYS_MMCSD_RAW_MODE_U_BOOT_SECTOR=0x4000 \
        CONFIG_SPL_FIT_IMAGE_KB=2048 CONFIG_SPL_FIT_IMAGE_MULTIPLE=2; do
        grep -Fxq "$expected" .config || die "Fixed SPL config mismatch: $expected"
    done
    "${CROSS_COMPILE}nm" spl/u-boot-spl > "$WORK/fixed-spl.nm" || die 'Cannot inspect SPL'
    if grep -Eq ' (spl_ab_|spl_get_current_slot|spl_write_ab_metadata|mmc_load_image_raw_partition)' "$WORK/fixed-spl.nm"; then
        die 'Unexpected A/B or partition loader in fixed SPL'
    fi
    grep -aFq 'E11: primary FIT header I/O failed; trying backup' spl/u-boot-spl.bin || die 'FIT read fallback missing'
    if grep -aFq 'LAB04' spl/u-boot-spl.bin; then die 'Test-only SPL rejected'; fi
    grep -q ' spl_load_simple_fit$' "$WORK/fixed-spl.nm" || die 'Missing FIT loader'
    grep -q ' spl_hang_reset$' "$WORK/fixed-spl.nm" || die 'Missing ROM reset handler'
fi
IDB="$WORK/idbloader.img"
./tools/mkimage -n rk3568 -T rksd \
    -d "$WORK/rkbin/bin/rk35/${DDR_BIN}:spl/u-boot-spl.bin" "$IDB" >/dev/null
magic="$(head -c 4 "$IDB" | od -An -tx1 | tr -d ' \n')"
[ "$magic" = "524b4e53" ] || die "生成的 idbloader 不是 RKNS 格式（magic=$magic）"

log "idbloader: $IDB ($(stat -c%s "$IDB") bytes)"
log "u-boot.itb: $ITB ($(stat -c%s "$ITB") bytes)"

if [[ ${E11_FIXED_SPL:-0} == 1 ]]; then
    (( $(stat -c%s "$IDB") <= 524288 )) || die 'IDB slot overflow'
    install -m644 "$IDB" "$OUT/idbloader.img"
    install -m644 "$ITB" "$OUT/u-boot.itb"
    if [[ ${E11_WDT:-0} == 1 ]]; then
        grep -aFq 'E11-WDT: primary timeout; backup only' "$IDB" || die 'Missing watchdog SPL'
        grep -aFq 'E11-WDT: armed' "$ITB" && grep -aFq 'E11-WDT: disarmed' "$ITB" || die 'Missing watchdog handoff'
        if grep -aEq 'LAB06|E11-PROBE06' "$IDB" "$ITB"; then die 'Test firmware rejected'; fi
    fi
    # Match the full zero-padded primary slot read by the RC4 preflight.
    slot_sha=$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1], "rb").read().ljust(2**21, bytes(1))).hexdigest())' "$ITB")
    sed -e "s/bfae7c0fda6dab4eb790ee9aa96f0d83afc5f22c95972e8f37491fed8a9d60d1/$slot_sha/" \
        -e 's/RC4: /Linux lab: /;s/ONCE02/matching Linux lab/g' \
        "$ROOT/tools/dev/e11-reboot-emmc" > "$OUT/e11-reboot-emmc"
    grep -Fq "[[ \$fit == $slot_sha ]]" "$OUT/e11-reboot-emmc" || die 'Missing FIT binding'
    bash -n "$OUT/e11-reboot-emmc"
    chmod 755 "$OUT/e11-reboot-emmc"
    (cd "$OUT" && sha256sum idbloader.img u-boot.itb e11-reboot-emmc > SHA256SUMS)
    log "Experimental components only: $OUT (requires BL32-safe boot scripts)"
    exit 0
fi
python3 "$ROOT/uboot/pack_uboot.py" \
    --idb "$IDB" \
    --itb "$ITB" \
    --out "$OUT" \
    --uboot-commit "$UBOOT_COMMIT" \
    --rkbin-commit "$RKBIN_COMMIT" \
    --defconfig "${UBOOT_DEFCONFIG}_defconfig" \
    --ddr-blob "$DDR_BIN" \
    --bl31-elf "$BL31_ELF" \
    --netlog "$E11_NETLOG"

log "完成：$OUT/e11-uboot-0x40_to_32mb.bin"
