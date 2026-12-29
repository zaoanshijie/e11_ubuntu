#!/bin/sh
# ai_manager 诊断。root 运行
#   sudo sh diag_ai_manager.sh              常规诊断
#   sudo sh diag_ai_manager.sh --trace-sql  开 PostgreSQL 语句日志抓它查的 kv key（抓完自动关掉）
A=${APP_NAME:-trim.ai-runtime-rk3566}

if [ "$1" = "--trace-sql" ]; then
  echo "=== 抓 ai_manager 的 SQL（这是找到 setting-data-vol 这个 key 的办法）"
  su postgres -c "psql -c \"ALTER SYSTEM SET log_statement='all';\"" >/dev/null 2>&1
  su postgres -c "psql -c 'SELECT pg_reload_conf();'" >/dev/null 2>&1
  systemctl restart ai_manager.service
  sleep 20
  echo "  --- kv 相关查询与绑定参数:"
  grep -A3 'from kv' /var/log/postgresql/postgresql-15-main.log 2>/dev/null \
    | grep -E 'DETAIL|select id' | tail -12 | sed 's/^/    /'
  su postgres -c "psql -c \"ALTER SYSTEM SET log_statement='none';\"" >/dev/null 2>&1
  su postgres -c "psql -c 'SELECT pg_reload_conf();'" >/dev/null 2>&1
  echo "  ✓ 语句日志已关闭"
  exit 0
fi

echo "=== 1. 服务与进程"
echo "  ai_manager: $(systemctl is-active ai_manager.service 2>/dev/null)"
ps -eo pid,etime,args 2>/dev/null | grep -E 'ai_manager|face_det|img2vec|txt2vec' | grep -v grep | sed 's/^/  /'
echo "  --- 服务二进制（三个 AI 服务是按需拉起的，没进程不代表坏了）:"
ls /usr/trim/lib/ai_manager/ 2>/dev/null | sed 's/^/    /'

echo
echo "=== 2. ai_manager 自己的 kv 表"
su postgres -c "psql -d ai_manager -c 'SELECT k, v FROM kv ORDER BY id;'" 2>&1 | sed 's/^/  /'
echo "  --- setting-data-vol 没设的话，日志会一直 'install patch ignore: dataVol not set'"
echo "      值要填卷 ID（如 1），填路径 /vol1 无效"

echo
echo "=== 3. 应用中心注册状态"
su postgres -c "psql -d appcenter -c \"SELECT id, app_name, version, status, install_volume_id, data_volume_id FROM app WHERE app_name LIKE '%ai-runtime%';\"" 2>&1 | sed 's/^/  /'
appcenter-cli list 2>&1 | sed 's/^/  /'

echo
echo "=== 4. 日志"
echo "  --- info.log 最后 20 行:"
tail -20 /usr/trim/logs/ai_manager/info.log 2>/dev/null | sed 's/^/    /'
echo "  --- error.log 最后 10 行:"
tail -10 /usr/trim/logs/ai_manager/error.log 2>/dev/null | sed 's/^/    /'
echo "  --- 日志最后修改时间（点 UI 没反应时看这个判断请求到没到）:"
stat -c '    %y  %n' /usr/trim/logs/ai_manager/*.log 2>/dev/null
date '+    现在: %F %T'

echo
echo "=== 5. 下载缓存里有什么（出现 nvidia 包 = 它没认出 RK NPU）"
ls /vol1/appcenter-downloads/ 2>/dev/null | sed 's/^/  /'

echo
echo "=== 6. NPU 设备与运行时"
ls /dev/dri/ 2>/dev/null | sed 's/^/  /'
[ -e /dev/rknpu ] && echo "  ✗ /dev/rknpu 存在会导致段错误，删掉" || echo "  ✓ 没有 /dev/rknpu，正确"
echo "  librknnrt.so: $(stat -c '%s' /usr/lib/librknnrt.so 2>/dev/null || echo '缺') B"
echo "  SoC: $(tr -d '\0' < /proc/device-tree/compatible 2>/dev/null)"
