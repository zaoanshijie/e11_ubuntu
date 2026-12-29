#!/bin/sh
# 卸载 AI 引擎（装官方版之前清理用）。root 运行
#   sudo sh remove_ai_runtime.sh
# USB 盘掉线 / 卷只读时，卷上的数据删不掉，脚本会留下补救脚本
A=${APP_NAME:-trim.ai-runtime-rk3566}
NAMES="$A trim.ai-runtime-rk3568"

echo "=== 1. 残留进程"
ps -eo pid,args 2>/dev/null | grep -E 'ai-runtime|face_det|img2vec|txt2vec' | grep -v grep | sed 's/^/  /' || echo "  ✓ 无"

echo
echo "=== 2. 删应用中心注册"
for n in $NAMES; do
  su postgres -c "psql -d appcenter -c \"DELETE FROM app WHERE app_name='$n';\"" 2>&1 | sed "s/^/  $n: /"
done

echo
echo "=== 3. 删控制文件"
for n in $NAMES; do
  rm -rf "/var/apps/$n"
done
ls -d /var/apps/trim.ai-runtime-* 2>/dev/null | sed 's/^/  还在: /' || echo "  ✓ 已清"

echo
echo "=== 4. 删卷上数据"
LEFTOVER=0
for base in /vol1 /vol2 /vol3; do
  [ -d "$base" ] || continue
  if mount | grep "$base " | grep -q emergency_ro || ! ls "$base/" >/dev/null 2>&1; then
    echo "  ✗ $base 只读或掉线，删不了"
    LEFTOVER=1
    continue
  fi
  for d in @appcenter @appmeta @appdata @apptemp @appconf @apphome; do
    for n in $NAMES; do
      [ -e "$base/$d/$n" ] && rm -rf "$base/$d/$n" && echo "  ✓ 删 $base/$d/$n"
    done
  done
done

echo
echo "=== 5. 删系统库与下载缓存"
rm -f /usr/lib/librknnrt.so
ldconfig 2>/dev/null
echo "  ✓ librknnrt.so 已删"
rm -rf /vol*/appcenter-downloads/trim.ai-runtime-rk3568-* \
       /vol*/appcenter-downloads/.wizard-payload-* 2>/dev/null
echo "  ✓ 下载缓存已清（其它运行时的包保留）"

echo
echo "=== 6. /dev/rknpu 不能有"
rm -f /dev/rknpu
echo "  ✓ 已确认"

if [ "$LEFTOVER" = "1" ]; then
  cat > /root/cleanup_ai_leftover.sh <<'EOF'
#!/bin/sh
# 盘恢复后补一刀
for base in /vol1 /vol2 /vol3; do
  for d in @appcenter @appmeta @appdata @apptemp @appconf @apphome; do
    for n in trim.ai-runtime-rk3566 trim.ai-runtime-rk3568; do
      [ -e "$base/$d/$n" ] && rm -rf "$base/$d/$n" && echo "已删 $base/$d/$n"
    done
  done
done
echo "清理完成"
EOF
  chmod +x /root/cleanup_ai_leftover.sh
  echo
  echo "  ⚠ 有卷没清干净，盘恢复后跑: sudo sh /root/cleanup_ai_leftover.sh"
fi

echo
echo "=== 7. 结果"
appcenter-cli list 2>&1 | sed 's/^/  /'
df -h /vol* 2>/dev/null | sed 's/^/  /'

echo
echo "=== 8. 这些保留不动（重装要用）"
echo "  NPU 驱动: $(dmesg 2>/dev/null | grep -o 'Initialized rknpu [0-9.]*' | tail -1)"
echo "  dataVol: $(su postgres -c "psql -d ai_manager -tAc \"SELECT v FROM kv WHERE k='setting-data-vol';\"" 2>/dev/null | tr -d ' ')"
echo "  模型选择: $(su postgres -c "psql -d ai_manager -tAc \"SELECT v FROM kv WHERE k LIKE '%model-user-selected%';\"" 2>/dev/null | tr '\n' ' ')"
