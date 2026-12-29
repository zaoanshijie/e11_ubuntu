#!/bin/sh
# 修两个让 ai_manager 罢工的问题。root 运行
#   1) venv 建在 target/penv，但 ai_manager 找 meta/penv
#   2) kv 里缺 setting-data-vol，导致一直 "install patch ignore: dataVol not set"
A=${APP_NAME:-trim.ai-runtime-rk3566}
APP=/var/apps/$A
VOLID=${DATA_VOL_ID:-1}

echo "=== 1. 补 meta 软链"
[ -d "$APP" ] || { echo "  ✗ $APP 不存在，先装 AI 引擎"; exit 1; }
META=$(readlink -f $APP/meta)
TARGET=$(readlink -f $APP/target)
echo "  meta   -> $META"
echo "  target -> $TARGET"
mkdir -p "$META"
for d in penv ld_lib models wheels; do
  if [ -e "$TARGET/$d" ]; then
    ln -sfn "$TARGET/$d" "$META/$d"
    echo "  ✓ meta/$d -> $TARGET/$d"
  fi
done

echo
echo "=== 2. 验证两条路径"
for p in meta target; do
  ls -d $APP/$p/penv/lib/python3.11/site-packages >/dev/null 2>&1 \
    && echo "  ✓ $p/penv/lib/python3.11/site-packages" \
    || echo "  ✗ $p/penv 不通"
done

echo
echo "=== 3. 修 cmd/ 里的旧应用名（rk3568 的包改名装时需要）"
grep -rl 'ai-runtime-rk3568' $APP/cmd/ 2>/dev/null | while read f; do
  sed -i "s#trim\.ai-runtime-rk3568#$A#g" "$f"
  echo "  ✓ 改 $f"
done

echo
echo "=== 4. 设 setting-data-vol（值是卷 ID，不是路径）"
su postgres -c "psql -d ai_manager -c \"
  INSERT INTO kv (k,v) VALUES ('setting-data-vol','$VOLID')
  ON CONFLICT (k) DO UPDATE SET v='$VOLID', updated_at=now();\"" 2>&1 | sed 's/^/  /'
su postgres -c "psql -d ai_manager -c 'SELECT k,v FROM kv;'" 2>&1 | sed 's/^/  /'

echo
echo "=== 5. main status"
bash $APP/cmd/main status >/dev/null 2>&1
echo "  退出码: $?  (0=正常)"

echo
echo "=== 6. 重启 ai_manager 并观察"
systemctl restart ai_manager.service
sleep 15
tail -12 /usr/trim/logs/ai_manager/info.log 2>/dev/null | sed 's/^/  /'
echo
if tail -5 /usr/trim/logs/ai_manager/info.log 2>/dev/null | grep -q 'dataVol not set'; then
  echo "  ✗ 还在报 dataVol not set，用 diag_ai_manager.sh --trace-sql 抓真实 key"
else
  echo "  ✓ dataVol 警告已消失"
fi
