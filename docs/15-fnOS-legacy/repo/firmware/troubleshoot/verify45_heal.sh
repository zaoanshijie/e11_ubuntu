#!/bin/sh
echo "=== 观察 90 秒（每分钟报一次）==="
a=$(dmesg 2>/dev/null | grep -c 'BTRFS error')
echo "  起始 btrfs 错误: $a"
for i in 1 2 3; do
  sleep 30
  n=$(dmesg 2>/dev/null | grep -c 'BTRFS error')
  c=$(btrfs device stats / 2>/dev/null | grep corruption | awk '{print $NF}')
  l=$(cut -d' ' -f1-3 /proc/loadavg)
  echo "  +$((i*30))s: btrfs=$n (新增 $((n-a)))  corruption=$c  负载=$l"
done

echo
echo "=== 最终健康检查"
echo "  --- 内核错误（本次启动）:"
dmesg 2>/dev/null | grep -icE 'error|Oops|BUG|panic' | sed 's/^/    行数: /'
dmesg 2>/dev/null | grep -iE 'error|Oops|BUG|panic' | grep -v 'BTRFS' | tail -5 | sed 's/^/    /'

echo
echo "  --- 日志目录是否正常（能写）:"
for f in /var/log/auth.log /var/log/syslog /var/log/apps/trim.media.log; do
  if [ -e "$f" ]; then
    echo "    $f: $(ls -la "$f" | awk '{print $5" B"}')"
  else
    echo "    $f: 不存在"
  fi
done
echo "    --- rsyslog 写错误（应 0）:"
journalctl -u rsyslog --since '2 min ago' --no-pager 2>/dev/null | grep -c 'write error' | sed 's/^/      /'

echo
echo "  --- 所有失败的服务:"
systemctl list-units --failed --no-pager 2>/dev/null | grep '●' | sed 's/^/    /' || echo "    (无)"

echo
echo "  --- 存储:"
df -h / /vol1 2>/dev/null | tail -2 | sed 's/^/    /'

echo
echo "  --- 网络:"
ip -br addr show eth0 2>/dev/null | awk '{print "    "$1" "$3}'
echo "    ping 网关: $(ping -c 2 -W 2 <网关IP> 2>/dev/null | tail -2 | head -1)"

echo
echo "  --- 摄像头/云台/面板:"
echo "    video 节点: $(ls /dev/video* 2>/dev/null | wc -l) 个"
echo "    RTSP: $(ss -tln 2>/dev/null | grep -c 8554) 监听"
echo "    ONVIF: $(ss -tln 2>/dev/null | grep -c 18089) 监听"
echo "    面板: $(ss -tln 2>/dev/null | grep -c 18657) 监听"
