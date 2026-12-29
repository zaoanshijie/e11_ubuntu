#!/bin/sh
# .45 摄像头复现：重启后验证
echo "########## $(hostname)  $(date '+%F %T')  内核 $(uname -r)"

echo
echo "=== 1. DTB 是否真的换了"
echo "  fnEnv: $(grep '^fdtfile=' /boot/fnEnv.txt)"
echo "  内核实际用的 DTB（看 /proc/device-tree 的 model 和关键节点）:"
echo "    model = $(tr -d '\0' < /proc/device-tree/model 2>/dev/null)"
for n in /proc/device-tree/e11-camera-test /proc/device-tree/video-capture@fdfe0000 \
         /proc/device-tree/i2c@fe5b0000 /proc/device-tree/pdm@fe440000 \
         /proc/device-tree/e11-microphones; do
  [ -e "$n" ] && echo "    ✓ $n" || echo "    ✗ $n"
done

echo
echo "=== 2. 摄像头链路 dmesg"
dmesg 2>/dev/null | grep -iE 'gc2083|rkcif|csi2|e11-camera|video-capture' | head -20 | sed 's/^/  /' || echo "  (无)"

echo
echo "=== 3. 驱动模块"
for m in e11gc dw_mipi_csi2rx rockchip_cif; do
  printf "  %-18s " "$m"
  lsmod 2>/dev/null | grep -q "^$m " && echo "✓ 已加载" || echo "- 未加载（服务会自己装）"
done

echo
echo "=== 4. 原有功能是否全部完好（最关键）"
echo "  NPU: $(dmesg 2>/dev/null | grep -o 'Initialized rknpu [0-9.]* for fde40000.npu' | tail -1)"
echo "  DRM: $(ls /dev/dri/ 2>/dev/null | tr '\n' ' ')"
echo "  内屏: $(for c in /sys/class/drm/card?-DSI-1; do [ -e "$c" ] && echo "$(basename $c):$(cat $c/status 2>/dev/null)"; done)"
echo "  背光: $(systemctl is-active e11-backlight.service 2>/dev/null)"
echo "  音频(ACM8623): $(systemctl is-active e11-audio.service 2>/dev/null)"
echo "  音量键: $(systemctl is-active e11-volkeys.service 2>/dev/null)"
echo "  NPU 频率: $(cat /sys/class/devfreq/fde40000.npu/cur_freq 2>/dev/null)"
echo "  声卡: $(cat /proc/asound/cards 2>/dev/null | grep -E '^\s*[0-9]' | tr '\n' '|')"
echo "  --- 网络: eth0 $(ip -br addr show eth0 2>/dev/null | awk '{print $3}')"

echo
echo "=== 5. 启动摄像头采集管线"
systemctl start e11-gc2083.service
sleep 6
echo "  服务状态: $(systemctl is-active e11-gc2083.service)"
systemctl status e11-gc2083.service --no-pager 2>/dev/null | head -12 | sed 's/^/  /'

echo
echo "=== 6. video 节点"
ls -la /dev/video* /dev/media* 2>/dev/null | sed 's/^/  /'
echo "  --- 媒体拓扑:"
D=/usr/local/lib/e11-gc2083
for m in /dev/media*; do
  [ -e "$m" ] || continue
  LD_LIBRARY_PATH=$D $D/media-ctl -d "$m" -p 2>&1 | grep -E 'entity|device node|fmt:|ENABLED' | head -18 | sed 's/^/    /'
done

echo
echo "=== 7. 采集实测（120 帧看帧率）"
D=/usr/local/lib/e11-gc2083
export PATH=$D:/usr/sbin:/usr/bin:/sbin:/bin
export LD_LIBRARY_PATH=$D
V=$(grep -lx rkcif-mipi0-id0 /sys/class/video4linux/video*/name 2>/dev/null | head -1)
if [ -n "$V" ]; then
  V=/dev/$(basename "$(dirname "$V")")
  echo "  设备: $V"
  timeout 40 v4l2-ctl -d "$V" --stream-mmap=4 --stream-count=120 --stream-to=/dev/null 2>&1 | tail -6 | sed 's/^/  /'
else
  echo "  ✗ 没找到 rkcif-mipi0-id0 节点"
fi

echo
echo "=== 8. 抓一帧存起来"
timeout 30 /usr/local/sbin/e11-camera jpg > /tmp/cam45.jpg 2>/tmp/cam45.err
echo "  退出码: $?  大小: $(stat -c%s /tmp/cam45.jpg 2>/dev/null) B"
head -3 /tmp/cam45.err 2>/dev/null | sed 's/^/  错误: /'
file /tmp/cam45.jpg 2>/dev/null | sed 's/^/  /'

echo
echo "=== 9. 摄像头服务（要不要开机自启）"
for s in e11-gc2083 e11-io e11-rtsp; do
  printf "  %-14s %s\n" "$s" "$(systemctl is-active $s 2>/dev/null)"
done
