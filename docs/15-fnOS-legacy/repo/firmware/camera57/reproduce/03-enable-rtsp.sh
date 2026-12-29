#!/bin/sh
D=/usr/local/lib/e11-gc2083
Y=$D/local.yml

echo "=== 1. 当前 local.yml"
cat "$Y" 2>/dev/null | sed 's/^/  /'

echo
echo "=== 2. 备份并改成监听局域网"
cp -a "$Y" "$Y.bak-$(date +%Y%m%d-%H%M%S)"
# 把 rtspAddress 的 127.0.0.1 改成 :（所有接口）
sed -i 's|^rtspAddress:.*|rtspAddress: :8554|' "$Y"
echo "  --- 改后:"
grep -E '^(rtspAddress|rtspTransports|hls|webrtc|rtmp)' "$Y" | sed 's/^/    /'
echo "  --- paths:"
sed -n '/^paths:/,$p' "$Y" | head -10 | sed 's/^/    /'

echo
echo "=== 3. 启用并启动 e11-rtsp"
systemctl enable e11-rtsp.service 2>&1 | sed 's/^/  /'
systemctl restart e11-rtsp.service
sleep 5
echo "  状态: $(systemctl is-active e11-rtsp.service) / $(systemctl is-enabled e11-rtsp.service)"

echo
echo "=== 4. 端口监听"
ss -tlnp 2>/dev/null | grep -E '8554' | sed 's/^/  /' || echo "  ✗ 没有监听"
echo "  --- 全部 mediamtx 端口:"
ss -tlnp 2>/dev/null | grep mediamtx | sed 's/^/    /'

echo
echo "=== 5. 本机拉流验证（runOnDemand 会先启动拍摄，等几秒）"
if command -v ffprobe >/dev/null 2>&1; then
  timeout 40 ffprobe -v error -rtsp_transport tcp -show_streams rtsp://127.0.0.1:8554/e11 2>&1 \
    | grep -E '^(codec_name|width|height|r_frame_rate|pix_fmt|bit_rate)=' | sed 's/^/  /'
else
  echo "  (没有 ffprobe)"
fi

echo
echo "=== 6. 从局域网 IP 拉一次（模拟 EasyNVR）"
MYIP=$(ip -br addr show eth0 2>/dev/null | awk '{print $3}' | cut -d/ -f1)
echo "  本机 IP: $MYIP"
if command -v ffprobe >/dev/null 2>&1 && [ -n "$MYIP" ]; then
  timeout 40 ffprobe -v error -rtsp_transport tcp -show_streams "rtsp://$MYIP:8554/e11" 2>&1 \
    | grep -E '^(codec_name|width|height|r_frame_rate)=' | sed 's/^/  /'
fi

echo
echo "=== 7. 防火墙"
for t in ufw firewall-cmd iptables nft; do
  command -v $t >/dev/null 2>&1 && echo "  ✓ 有 $t" || echo "  - 没有 $t"
done
ufw status 2>/dev/null | head -5 | sed 's/^/  ufw: /'
nft list ruleset 2>/dev/null | grep -c . | sed 's/^/  nft 规则行数: /'

echo
echo "=== 8. mediamtx 日志"
journalctl -u e11-rtsp.service -n 12 --no-pager 2>&1 | tail -10 | sed 's/^/  /'
