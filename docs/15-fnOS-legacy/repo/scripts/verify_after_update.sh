#!/bin/sh
# =====================================================================
#  fnOS 在线更新后 —— 验证之前做的所有改动有没有被冲掉
#
#  用法:  sudo sh verify_after_update.sh
#
#  检查项按「被冲掉的概率」排序：
#    高危  out-of-tree 内核模块（内核一升级 vermagic 就不匹配）
#    中危  DTB（更新可能重写 /boot）
#    低危  systemd 服务、分区布局、卷
# =====================================================================
set -u

if [ -t 1 ]; then
  R=$(printf '\033[31m'); G=$(printf '\033[32m')
  Y=$(printf '\033[33m'); N=$(printf '\033[0m')
else
  R=''; G=''; Y=''; N=''
fi
ok()   { echo "${G}  ✓${N} $*"; PASS=$((PASS+1)); }
bad()  { echo "${R}  ✗${N} $*"; FAIL=$((FAIL+1)); }
warn() { echo "${Y}  !${N} $*"; }
step() { echo; echo "=== $*"; }

PASS=0; FAIL=0

KVER=$(uname -r)
DTB=/sys/firmware/devicetree/base
MODDIR=/lib/modules/$KVER/extra

echo "======================================================="
echo "  fnOS 更新后验证"
echo "======================================================="
echo "  内核: $KVER"
echo "  开机: $(uptime | sed 's/.*up //; s/,.*//')"
VER=""
for f in /etc/trim/version /etc/fnos-release /etc/fnos_version /usr/trim/etc/version; do
  [ -f "$f" ] && { VER=$(head -1 "$f" 2>/dev/null); break; }
done
echo "  系统版本: ${VER:-读不到（不影响检查）}"

# =====================================================================
step "1. 内核版本（决定 out-of-tree 模块还能不能用）"
# =====================================================================
echo "  当前内核: $KVER"
echo "  期望内核: 6.18.18.c1202-trim（编译 acm8623.ko / 88x2es.ko 时的版本）"
if [ "$KVER" = "6.18.18.c1202-trim" ]; then
  ok "内核没变，out-of-tree 模块的 vermagic 还匹配"
else
  warn "内核变了！下面所有 .ko 都可能加载失败"
  warn "需要重编: 见 e11-audio-patch/src/build_on_device.sh"
  warn "           e11-wifi-patch/src/build_rtl8822es.sh"
fi

# =====================================================================
step "2. 音频驱动 acm8623.ko【高危】"
# =====================================================================
if lsmod | grep -q '^acm8623'; then
  ok "acm8623 已加载"
else
  bad "acm8623 没加载"
  echo "      查: dmesg | grep -i acm8623"
  dmesg 2>/dev/null | grep -iE 'acm8623|invalid module|version magic' | tail -5 | sed 's/^/        /'
  echo "      修: cd e11-audio-patch && sudo ./install.sh"
fi

if [ -f "$MODDIR/acm8623.ko" ]; then
  ok "$MODDIR/acm8623.ko 在位"
else
  bad "extra/acm8623.ko 不见了"
  echo "      修: cd e11-audio-patch && sudo ./install.sh"
fi

echo "  --- 声卡:"
if aplay -l 2>/dev/null | grep -q 'i2s1-sound'; then
  ok "rockchip,i2s1-sound 正常"
  aplay -l 2>/dev/null | grep 'card 0' | sed 's/^/      /'
elif aplay -l 2>/dev/null | grep -q 'card 0'; then
  bad "声卡在但不是 i2s1-sound"
  aplay -l 2>/dev/null | grep 'card 0' | sed 's/^/      /'
  echo "      多半是 DTB 被重写了（spdif 抢 gpio1-4）"
else
  bad "没有声卡"
fi

echo "  --- 音量控件:"
if amixer -c 0 scontrols 2>/dev/null | grep -q 'Playback Volume Left'; then
  ok "Playback Volume Left/Right 可用"
  for c in "Playback Volume Left" "Playback Volume Right"; do
    V=$(amixer -c 0 cget name="$c" 2>/dev/null | grep ': values=' | sed 's/.*: values=//')
    [ -n "$V" ] && echo "      $c = $V ($(awk -v v="$V" 'BEGIN{printf "%.1f", -104.0+v*0.5}') dB)"
  done
else
  bad "音量控件不可用"
fi

# =====================================================================
step "3. 实体音量键【中危】"
# =====================================================================
if [ -d "$DTB/adc-keys" ]; then
  ok "DTB 里 /adc-keys 还在"
else
  bad "DTB 里 /adc-keys 没了"
  echo "      修: dtb_merge_keys.py 重新生成 DTB"
fi

EVK=""
for e in /sys/class/input/event*; do
  [ -d "$e" ] || continue
  _n=$(cat "$e/device/name" 2>/dev/null)
  [ "$_n" = "adc-keys" ] && EVK="/dev/input/$(basename "$e")"
done
unset _n
[ -n "$EVK" ] && ok "按键设备: $EVK" || bad "没有 adc-keys 输入设备"

if [ -d /sys/bus/iio/devices/iio:device0 ]; then
  RAW=$(cat /sys/bus/iio/devices/iio:device0/in_voltage0_raw 2>/dev/null)
  ok "SAR ADC 在位 (raw=$RAW)"
  if dmesg 2>/dev/null | grep -q 'supply vref not found'; then
    bad "vref-supply 丢了（saradc 会 probe -EINVAL）"
    echo "      修: dtb_merge_keys.py 重新生成 DTB"
  fi
else
  bad "没有 IIO 设备"
  echo "      查: dmesg | grep -i saradc"
fi

A=$(systemctl is-active e11-volkeys.service 2>/dev/null || echo unknown)
E=$(systemctl is-enabled e11-volkeys.service 2>/dev/null || echo unknown)
[ "$A" = "active" ] && ok "e11-volkeys.service active=$A enabled=$E" \
                    || bad "e11-volkeys.service active=$A enabled=$E"
[ -f /usr/local/bin/e11-volkeys.py ] && ok "e11-volkeys.py 在位" || bad "e11-volkeys.py 不见了"

# =====================================================================
step "4. WiFi 驱动 88x2es.ko【高危】"
# =====================================================================
# 注意：试验机 .57 中途重刷过系统，WiFi 驱动被冲掉了。
# 如果这台是 .57 且下面全红，说明「本来就没装」，不是更新冲掉的。
if lsmod | grep -q '^88x2es'; then
  ok "88x2es 已加载"
  if [ -e /sys/class/net/wlan0 ]; then
    echo "      wlan0: $(cat /sys/class/net/wlan0/address)"
    if command -v iw >/dev/null 2>&1; then
      iw dev wlan0 link 2>/dev/null | grep -E 'SSID|signal' | sed 's/^/      /'
    fi
  else
    warn "88x2es 加载了但没有 wlan0"
  fi
else
  bad "88x2es 没加载"
  echo "      查: dmesg | grep -iE '88x2es|RTW|version magic'"
  dmesg 2>/dev/null | grep -iE '88x2es|rtw|version magic|invalid module' | tail -5 | sed 's/^/        /'
  echo "      修: cd e11-wifi-patch && sudo ./install.sh"
  echo "      （.57 重刷过系统，本来就没装；.45 才有）"
fi

[ -f "$MODDIR/88x2es.ko" ] && ok "extra/88x2es.ko 在位" || bad "extra/88x2es.ko 不见了"
[ -f /lib/firmware/rtl8822es_fw ] && ok "rtl8822es_fw 在位" || bad "rtl8822es_fw 不见了"
[ -f /etc/modprobe.d/88x2es.conf ] && ok "88x2es.conf（blacklist aic8800）在位" \
                                   || bad "88x2es.conf 不见了，aic8800 可能又来抢"
[ -f /etc/NetworkManager/conf.d/00-e11-wifi-mac.conf ] \
  && ok "MAC preserve 配置在位" || warn "MAC preserve 配置不见了（MAC 会随机化）"

# =====================================================================
step "5. 内屏 / 背光【高危】"
# =====================================================================
# 注意：内屏补丁只装在正式机 .45，试验机 .57 本来就没有。
if lsmod | grep -q '^e11_panel'; then ok "e11_panel 已加载"; else bad "e11_panel 没加载"; fi
if lsmod | grep -q '^e11_backlight'; then ok "e11_backlight 已加载"; else bad "e11_backlight 没加载"; fi

for f in e11_panel.ko e11_backlight.ko; do
  [ -f "$MODDIR/$f" ] && ok "$MODDIR/$f 在位" || bad "$MODDIR/$f 不见了"
done

if [ -e /sys/class/drm/card0-DSI-1/status ]; then
  ST=$(cat /sys/class/drm/card0-DSI-1/status 2>/dev/null)
  [ "$ST" = "connected" ] && ok "DSI-1 connected" || bad "DSI-1 status=$ST"
else
  warn "没有 card0-DSI-1（试验机 .57 本来就没装内屏补丁）"
fi

A=$(systemctl is-active e11-backlight.service 2>/dev/null || echo unknown)
E=$(systemctl is-enabled e11-backlight.service 2>/dev/null || echo unknown)
if [ "$A" = "active" ]; then
  ok "e11-backlight.service active=$A enabled=$E"
else
  warn "e11-backlight.service active=$A enabled=$E（.57 本来就没装）"
fi

ROT=$(cat /sys/class/graphics/fbcon/rotate 2>/dev/null || echo '?')
[ "$ROT" = "3" ] && ok "fbcon rotate=3（方向正确）" || warn "fbcon rotate=$ROT（应为 3；.57 没装内屏补丁）"

if dmesg 2>/dev/null | grep -q 'nobody cared'; then
  bad "IRQ 风暴还在（USB-C husb311 的 compatible 被改回去了？）"
  dmesg 2>/dev/null | grep 'nobody cared' | tail -2 | sed 's/^/      /'
else
  ok "没有 IRQ 风暴"
fi

# =====================================================================
step "6. DTB【中危】"
# =====================================================================
DST=/boot/dtb/rockchip/rk3566-box-demo.dtb
if [ -f "$DST" ]; then
  MD5=$(md5sum "$DST" | cut -d' ' -f1)
  echo "  当前 DTB md5: $MD5"
  echo "  期望（s4_final）: 385d162f1bffbcf5605a5da21e3d14dd"
  if [ "$MD5" = "385d162f1bffbcf5605a5da21e3d14dd" ]; then
    ok "DTB 没被改"
  elif [ "$MD5" = "b38f0bfa1e65a6c30e57cb385de3e574" ]; then
    ok "DTB 是旧版 keys2（含摄像头节点，同样可用）"
  else
    warn "DTB 变了，检查下面各项"
  fi
  echo "  大小: $(stat -c %s "$DST") B（s4_final 是 59396 B，旧 keys2 是 61256 B，p15 原版 58368 B）"
  ls -la /boot/dtb/rockchip/*.bak* 2>/dev/null | tail -5 | sed 's/^/      备份: /'
else
  bad "$DST 不存在"
fi

echo "  --- 关键节点:"
for n in sound adc-keys "i2c@fe5c0000/acm8623@0c" spdif@fe460000; do
  if [ -d "$DTB/$n" ]; then
    if [ -e "$DTB/$n/status" ]; then
      ST=$(tr '\0' ' ' < "$DTB/$n/status" 2>/dev/null)
    else
      ST="okay(默认)"
    fi
    case "$n" in
      spdif*) case "$ST" in *disabled*) ok "$n status=disabled" ;; *) bad "$n status=$ST（会抢 gpio1-4）" ;; esac ;;
      *) ok "$n 存在 (status=$ST)" ;;
    esac
  else
    [ "$n" = "spdif@fe460000" ] && ok "$n 不存在（已删掉，更好）" || bad "$n 不见了"
  fi
done

if dmesg 2>/dev/null | grep -q 'already requested by fe460000.spdif'; then
  bad "gpio1-4 被 spdif 抢了"
  dmesg 2>/dev/null | grep -E 'pin-36|gpio1-4' | tail -3 | sed 's/^/      /'
  echo "      修: dtb_merge_nospdif.py 重新生成 DTB"
else
  ok "没有 spdif/i2s1 引脚冲突"
fi

# =====================================================================
step "7. 分区布局【低危】"
# =====================================================================
P2_MIB=$(( $(cat /sys/class/block/mmcblk0p2/size) / 2048 ))
echo "  p2 大小: $P2_MIB MiB（期望 10304）"
[ "$P2_MIB" = "10304" ] && ok "p2 分区没变" || bad "p2 变成 $P2_MIB MiB"

echo "  --- 分区表:"
parted -s /dev/mmcblk0 unit MiB print 2>/dev/null | tail -6 | sed 's/^/    /'

DS=$(btrfs filesystem usage / 2>/dev/null | grep -E '^\s+Device size:' | awk '{print $3}')
echo "  btrfs Device size: $DS（期望 10.00GiB）"
case "$DS" in 10.*) ok "btrfs 大小没变" ;; *) bad "btrfs 变成 $DS" ;; esac

# =====================================================================
step "8. 存储空间 / Docker【低危】"
# =====================================================================
NROW=$(psql -U postgres -d trim -tAc 'SELECT count(*) FROM mount;' 2>/dev/null | tr -d ' ')
echo "  mount 表记录数: ${NROW:-读不到}"
if [ "${NROW:-0}" -ge 1 ]; then ok "卷还在"; else bad "卷不见了，要重新在 Web 界面建"; fi

for v in /vol1 /vol2 /vol00; do
  [ -d "$v" ] || continue
  M=$(findmnt -n -o SOURCE "$v" 2>/dev/null)
  if [ -n "$M" ]; then
    ok "$v 已挂载 <- $M"
    df -h "$v" 2>/dev/null | tail -1 | sed 's/^/      /'
  else
    [ "$v" = "/vol00" ] && warn "$v 未挂载（装机遗留空目录，正常）" || bad "$v 未挂载"
  fi
done

A=$(systemctl is-active docker.service 2>/dev/null || echo unknown)
[ "$A" = "active" ] && ok "docker.service active" || bad "docker.service active=$A"
if command -v docker >/dev/null 2>&1 && [ "$A" = "active" ]; then
  echo "      data-root: $(docker info 2>/dev/null | grep -i 'Docker Root Dir' | awk '{print $NF}')"
  echo "      容器: $(docker ps -q 2>/dev/null | wc -l) 个在跑"
  echo "      镜像: $(docker images -q 2>/dev/null | wc -l) 个"
fi

echo "  --- 已装应用:"
appcenter-cli list 2>&1 | head -12 | sed 's/^/    /'

# =====================================================================
step "9. 权限（audio / input 组）"
# =====================================================================
for g in audio input; do
  getent group "$g" >/dev/null 2>&1 || { warn "没有 $g 组"; continue; }
  if id -nG admin 2>/dev/null | tr ' ' '\n' | grep -qx "$g"; then
    ok "admin 在 $g 组"
  else
    bad "admin 不在 $g 组（amixer 会报 Invalid card number）"
    echo "      修: sudo usermod -aG $g admin，然后重新登录"
  fi
done

# =====================================================================
echo
echo "======================================================="
echo "  通过 $PASS 项，失败 $FAIL 项"
echo "======================================================="
if [ "$FAIL" -gt 0 ]; then
  echo
  echo "  修复入口:"
  echo "    音频+音量键:  cd e11-audio-patch && sudo ./install.sh"
  echo "    WiFi:         cd e11-wifi-patch  && sudo ./install.sh"
  echo "    内屏+背光:    cd e11-panel-patch && sudo ./install.sh"
  echo "    DTB:          dtb_merge_audio.py → dtb_merge_keys.py → dtb_merge_nospdif.py"
  echo "    分区:         shrink_sfdisk.sh"
  echo "    卷:           Web 界面重新建"
fi
[ "$FAIL" = 0 ]
