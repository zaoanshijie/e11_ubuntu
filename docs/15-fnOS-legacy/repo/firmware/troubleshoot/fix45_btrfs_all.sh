#!/bin/sh
set -u
echo "=== 1. 先看谁在用这些文件"
for f in /var/log/apps/trim.media.log /var/log/apps/trim.music.log /var/log/apps/trim.photos.log /usr/trim/var/eventlogger_service/logger_data.db3; do
  [ -e "$f" ] && echo "  $f: $(ls -la "$f" | awk '{print $5" B"}')"
done
echo "  --- 持有 db3 的进程:"
fuser -v /usr/trim/var/eventlogger_service/logger_data.db3 2>&1 | head -5 | sed 's/^/    /'

echo
echo "=== 2. 找 eventlogger 服务"
systemctl list-units --all --no-pager 2>/dev/null | grep -i eventlog | sed 's/^/  /'

echo
echo "=== 3. 停掉占用 db3 的服务"
for s in trim.eventlogger eventlogger_service; do
  systemctl stop "$s" 2>/dev/null && echo "  停了 $s"
done
pkill -f eventlogger 2>/dev/null && echo "  pkill eventlogger" || echo "  没有 eventlogger 进程"
sleep 2

echo
echo "=== 4. 删掉 4 个损坏文件"
for f in /var/log/apps/trim.media.log /var/log/apps/trim.music.log /var/log/apps/trim.photos.log; do
  if [ -e "$f" ]; then
    rm -f "$f" && echo "  ✓ 删 $f" || echo "  ✗ 删不掉 $f"
  else
    echo "  - $f 已不存在"
  fi
done

DB=/usr/trim/var/eventlogger_service/logger_data.db3
if [ -e "$DB" ]; then
  # 试着备份（大概率失败）
  if cp "$DB" /tmp/logger_data.db3.bak 2>/dev/null; then
    echo "  ⚠ db3 竟然读出来了，已备份 /tmp/logger_data.db3.bak"
    rm -f /tmp/logger_data.db3.bak
  else
    echo "  ✓ db3 读不出来（块损坏，符合预期）"
  fi
  rm -f "$DB" && echo "  ✓ 删 db3（服务会重建）" || echo "  ✗ db3 删不掉"
else
  echo "  - db3 已不存在"
fi

echo
echo "=== 5. 清 dmesg 并重启相关服务"
dmesg -C 2>/dev/null
for s in trim.eventlogger eventlogger_service; do
  systemctl start "$s" 2>/dev/null && echo "  启动 $s"
done
sleep 3

echo
echo "=== 6. 观察 15 秒（关键判断：错误是否彻底停止）"
a=$(dmesg 2>/dev/null | grep -c 'BTRFS error')
echo "  起始: $a"
sleep 15
b=$(dmesg 2>/dev/null | grep -c 'BTRFS error')
echo "  15 秒后: $b"
echo "  → 新增 $(( b - a )) 条"
if [ "$b" -eq 0 ]; then
  echo "  ✅ btrfs 错误彻底停止"
else
  echo "  ⚠ 还有错误，看下面明细:"
  dmesg 2>/dev/null | grep 'BTRFS' | tail -6 | sed 's/^/    /'
fi

echo
echo "=== 7. 系统状态"
echo "  负载: $(cat /proc/loadavg)"
btrfs device stats / 2>/dev/null | grep corruption | sed 's/^/  /'
echo "  --- 核心服务:"
for s in e11-gc2083 e11-rtsp e11-onvif e11-power e11-volkeys e11panel-runtime trim_app_center docker; do
  printf "  %-20s %s\n" "$s" "$(systemctl is-active $s 2>/dev/null)"
done
