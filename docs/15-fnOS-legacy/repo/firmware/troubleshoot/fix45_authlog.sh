#!/bin/sh
set -u
echo "=== 1. 修复前状态"
echo "  corrupt 计数: $(dmesg 2>/dev/null | grep -oE 'corrupt [0-9]+' | tail -1)"
echo "  auth.log 大小: $(stat -c '%s B' /var/log/auth.log 2>/dev/null || echo '取不到')"

echo
echo "=== 2. 停止 rsyslog（它在死循环写这个文件）"
systemctl stop rsyslog
sleep 1
echo "  状态: $(systemctl is-active rsyslog)"

echo
echo "=== 3. 处理损坏的 auth.log"
# 先尝试读出来备份（大概率读不出来）
if cp /var/log/auth.log /tmp/auth.log.bad 2>/dev/null; then
  echo "  ⚠ 竟然读出来了，已备份到 /tmp/auth.log.bad"
else
  echo "  ✓ 读不出来（符合预期，块已损坏）"
  rm -f /tmp/auth.log.bad
fi
# 删除坏文件
rm -f /var/log/auth.log
echo "  删除后: $(ls -la /var/log/auth.log 2>/dev/null || echo '已不存在 ✓')"

echo
echo "=== 4. 清空内核环形缓冲（方便观察新错误）"
dmesg -C 2>/dev/null && echo "  ✓ 已清空" || echo "  清理失败（不影响）"

echo
echo "=== 5. 重启 rsyslog，让它新建文件"
systemctl start rsyslog
sleep 3
echo "  状态: $(systemctl is-active rsyslog)"
echo "  新文件: $(ls -la /var/log/auth.log 2>/dev/null | awk '{print $5" B"}' || echo '还没创建')"

echo
echo "=== 6. 观察 10 秒，看错误是否停止"
sleep 10
echo "  --- 新的 btrfs 错误（应为空）:"
dmesg 2>/dev/null | grep -c 'BTRFS error' | sed 's/^/    数量: /'
dmesg 2>/dev/null | grep 'BTRFS error' | tail -3 | sed 's/^/    /'
echo "  --- rsyslog 还报写失败吗:"
journalctl -u rsyslog --since '20 sec ago' --no-pager 2>/dev/null | grep -c 'write error' | sed 's/^/    写错误次数: /'

echo
echo "=== 7. 修复后系统状态"
echo "  负载: $(cat /proc/loadavg)"
echo "  --- 失败的服务:"
systemctl list-units --failed --no-pager 2>/dev/null | grep -E '●' | sed 's/^/    /' || echo "    (无)"
