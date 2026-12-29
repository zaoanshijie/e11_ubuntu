#!/bin/sh
echo "########## $(hostname)  $(date '+%F %T')"
echo "  启动于: $(uptime -s)   已运行: $(uptime -p)"
echo "  负载: $(cat /proc/loadavg)"

echo
echo "=== 1. CPU 占用 Top 10"
ps -eo pid,pcpu,pmem,etime,args --sort=-pcpu 2>/dev/null | head -11 | sed 's/^/  /'

echo
echo "=== 2. 失败/重启中的服务"
systemctl list-units --failed --no-pager 2>/dev/null | head -10 | sed 's/^/  /'
echo "  --- 重启次数最多的服务:"
for s in $(systemctl list-units --type=service --state=running --no-pager --plain 2>/dev/null | awk '{print $1}' | head -40); do
  n=$(systemctl show "$s" -p NRestarts --value 2>/dev/null)
  [ -n "$n" ] && [ "$n" != "0" ] && echo "    $n  $s"
done | sort -rn | head -6

echo
echo "=== 3. 屏幕在刷什么（最近的内核消息）"
dmesg 2>/dev/null | tail -25 | sed 's/^/  /'

echo
echo "=== 4. 内核有没有报错/Oops"
dmesg 2>/dev/null | grep -icE 'error|fail|Oops|BUG|panic' | sed 's/^/  错误行数: /'
dmesg 2>/dev/null | grep -iE 'error|fail|Oops|BUG|panic' | tail -8 | sed 's/^/  /'

echo
echo "=== 5. 关键服务状态"
for s in e11-gc2083 e11-rtsp e11-io e11-onvif e11-power e11-volkeys e11panel-runtime trim_app_center trim.photos; do
  printf "  %-20s %s\n" "$s" "$(systemctl is-active $s 2>/dev/null || echo none)"
done

echo
echo "=== 6. 存储（vol1 是否挂载）"
df -h / /vol1 /vol2 2>/dev/null | tail -3 | sed 's/^/  /'
echo "  --- 当前 fdtfile: $(grep '^fdtfile=' /boot/fnEnv.txt 2>/dev/null)"

echo
echo "=== 7. 最近 5 分钟 journal 里的高频重复消息"
journalctl --since '5 min ago' --no-pager 2>/dev/null | grep -vE '^-- ' | awk '{$1="";$2="";$3="";print}' | sort | uniq -c | sort -rn | head -8 | sed 's/^/  /'
