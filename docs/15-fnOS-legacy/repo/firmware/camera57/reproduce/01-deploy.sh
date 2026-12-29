#!/bin/sh
# 在 .45 上部署摄像头（GC2083）。以 root 运行
set -u
DTB=rockchip/rk3566-e11-io57.dtb
STAMP=$(date +%Y%m%d-%H%M%S)

echo "=== 0. 环境确认"
echo "  主机: $(hostname)  内核: $(uname -r)"
echo "  SoC: $(tr -d '\0' < /proc/device-tree/compatible)"
echo "  当前 fdtfile: $(grep '^fdtfile=' /boot/fnEnv.txt)"
echo "  当前 box-demo.dtb md5: $(md5sum /boot/dtb/rockchip/rk3566-box-demo.dtb | cut -d' ' -f1)"
echo "  （期望 54978691b908cba245f9874f91622608 = NPU 版，camera57/base.dtb 同源）"

if ! uname -r | grep -q '^6\.18\.18\.c1202-trim$'; then
  echo "  ⚠ 内核不是 6.18.18.c1202-trim，.ko 可能不匹配！"
fi

echo
echo "=== 1. 备份（fnEnv + 当前 DTB）"
cp -a /boot/fnEnv.txt "/boot/fnEnv.txt.campre45"
cp -a /boot/dtb/rockchip/rk3566-box-demo.dtb "/boot/dtb/rockchip/rk3566-box-demo.dtb.bak-campre-$STAMP"
ls -la /boot/fnEnv.txt.campre45 "/boot/dtb/rockchip/rk3566-box-demo.dtb.bak-campre-$STAMP" | sed 's/^/  /'
echo "  ✓ 备份完成"

echo
echo "=== 2. 解包部署物到 /"
tar xzf /tmp/cam57_deploy.tgz -C / 2>&1 | sed 's/^/  /'
echo "  --- /usr/local/lib/e11-gc2083:"
ls -la /usr/local/lib/e11-gc2083/ 2>/dev/null | awk '{print "    "$5" B  "$9}' | grep -v '^    B'
echo "  --- 工具:"
ls -la /usr/local/sbin/e11-camera /usr/local/sbin/e11-io-start 2>/dev/null | awk '{print "    "$1" "$9}'

echo
echo "=== 3. 刷摄像头 DTB"
cp /tmp/rk3566-e11-io57.dtb "/boot/dtb/rockchip/rk3566-e11-io57.dtb"
sync
echo "  刷入 md5: $(md5sum /boot/dtb/rockchip/rk3566-e11-io57.dtb | cut -d' ' -f1)  （期望 c1e494072ca85abc91ce4f2d620df127）"
ls -la /boot/dtb/rockchip/rk3566-e11-io57.dtb | sed 's/^/  /'

echo
echo "=== 4. 改 fnEnv 的 fdtfile"
sed -i "s|^fdtfile=.*|fdtfile=$DTB|" /boot/fnEnv.txt
sync
echo "  --- 改后:"
grep -E '^(fdtfile|extraargs|kernelfile|soc)=' /boot/fnEnv.txt | sed 's/^/    /'

echo
echo "=== 5. 写还原脚本 /root/restore45-cam.sh"
cat > /root/restore45-cam.sh <<'EOF'
#!/bin/sh
# 把 .45 的 boot 选择还原到摄像头之前（不影响 /boot/dtb 里的文件）
set -eu
if [ ! -f /boot/fnEnv.txt.campre45 ]; then
  echo "备份 /boot/fnEnv.txt.campre45 不存在，无法还原" >&2; exit 1
fi
systemctl disable e11-gc2083.service 2>/dev/null || true
systemctl disable e11-rtsp.service 2>/dev/null || true
systemctl disable e11-io.service 2>/dev/null || true
cp -p /boot/fnEnv.txt.campre45 /boot/fnEnv.txt
sync
echo "已还原 fdtfile："
grep '^fdtfile=' /boot/fnEnv.txt
echo "重启后生效。"
EOF
chmod +x /root/restore45-cam.sh
echo "  ✓ /root/restore45-cam.sh"

echo
echo "=== 6. 服务（先不 enable，重启后再决定）"
for s in e11-gc2083 e11-io e11-rtsp; do
  printf "  %-14s 文件=%s  启用=%s  运行=%s\n" "$s" \
    "$([ -f /etc/systemd/system/$s.service ] && echo 有 || echo 无)" \
    "$(systemctl is-enabled $s 2>/dev/null || echo no)" \
    "$(systemctl is-active $s 2>/dev/null || echo no)"
done
systemctl daemon-reload 2>/dev/null
echo "  ✓ daemon-reload"

echo
echo "=== 7. 部署前状态快照（重启后对比）"
echo "  NPU: $(dmesg 2>/dev/null | grep -o 'Initialized rknpu [0-9.]*' | tail -1)"
echo "  DRM: $(ls /dev/dri/ 2>/dev/null | tr '\n' ' ')"
echo "  内屏: $(for c in /sys/class/drm/card?-DSI-1; do [ -e "$c" ] && echo "$(basename $c):$(cat $c/status 2>/dev/null)"; done)"
echo "  video: $(ls /dev/video* 2>/dev/null | tr '\n' ' ')"
echo "  音频服务: $(systemctl is-active e11-audio.service 2>/dev/null)"

echo
echo "=== 8. 磁盘"
df -h /boot / 2>/dev/null | sed 's/^/  /'

echo
echo "✅ 部署完成，需要重启让 DTB 生效"
echo "   还原（万一有问题）：sudo sh /root/restore45-cam.sh && sudo reboot"
