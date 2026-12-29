#!/bin/sh
# NPU + AI 引擎一体验证。root 运行：sudo sh verify_npu.sh
# 环境变量 APP_NAME 可覆盖应用名
A=${APP_NAME:-trim.ai-runtime-rk3566}
APP=/var/apps/$A
M=$APP/target/models

echo "=== 1. NPU 驱动"
dmesg 2>/dev/null | grep -i 'rknpu' | grep -viE 'cma|Modules linked|gem_' | head -8 | sed 's/^/  /'
echo "  --- 模块引用:"
lsmod 2>/dev/null | grep -E '^rknpu' | sed 's/^/    /'

echo
echo "=== 2. DRM 节点（NPU 抢 card0，显示挪到 card1 是正常现象）"
ls /dev/dri/ 2>/dev/null | sed 's/^/  /'
for c in /sys/class/drm/card?; do
  [ -e "$c" ] && echo "    $(basename $c) = $(cat $c/device/uevent 2>/dev/null | grep DRIVER | cut -d= -f2)"
done
echo "  --- 内屏:"
for c in /sys/class/drm/card?-DSI-1; do
  [ -e "$c" ] && echo "    $(basename $c): $(cat $c/status 2>/dev/null)"
done

echo
echo "=== 3. devfreq"
for f in governor cur_freq available_frequencies; do
  echo "  $f = $(cat /sys/class/devfreq/fde40000.npu/$f 2>/dev/null)"
done

echo
echo "=== 4. CMA / 内存（决定模型能不能加载）"
grep -E 'MemAvailable|CmaTotal|CmaFree' /proc/meminfo | sed 's/^/  /'
echo "  cmdline: $(cat /proc/cmdline | tr ' ' '\n' | grep -i cma)"

echo
echo "=== 5. AI 引擎安装状态"
if [ ! -d "$APP" ]; then
  echo "  ✗ $APP 不存在（没装）"
else
  echo "  应用中心: $(appcenter-cli status $A 2>/dev/null)"
  echo "  librknnrt.so: $(stat -c '%s' /usr/lib/librknnrt.so 2>/dev/null || echo '缺') B"
  echo "  模型: $(ls $M/ 2>/dev/null | wc -l) 个"
  bash $APP/cmd/main status >/dev/null 2>&1
  echo "  main status 退出码: $?  (0=正常 3=venv 没找到)"
  echo "  venv 两条路径:"
  for p in meta target; do
    ls -d $APP/$p/penv/lib/python3.11/site-packages >/dev/null 2>&1 \
      && echo "    ✓ $p/penv" || echo "    ✗ $p/penv 不通（跑 fix_paths_and_datavol.sh）"
  done
fi
echo "  ai_manager: $(systemctl is-active ai_manager.service 2>/dev/null)"

echo
echo "=== 6. /dev/rknpu 不能存在"
if [ -e /dev/rknpu ]; then
  echo "  ✗ /dev/rknpu 存在！它会让 librknnrt 段错误，马上删：rm -f /dev/rknpu"
else
  echo "  ✓ 没有，正确"
fi

if [ -d "$M" ]; then
echo
echo "=== 7. 模型加载实测"
$APP/meta/penv/bin/python3 - <<'PYEOF' 2>&1 | grep -vE '^I RKNN|^W ' | sed 's/^/  /'
import os, gc
try:
    from rknnlite.api import RKNNLite
except Exception as e:
    print("  ✗ rknnlite 导入失败:", e); raise SystemExit
M="/var/apps/%s/target/models/" % os.environ.get("APP_NAME","trim.ai-runtime-rk3566")
for m in sorted(os.listdir(M)):
    if not m.endswith('.rknn'): continue
    r = RKNNLite(verbose=False)
    ld = r.load_rknn(M+m)
    it = r.init_runtime() if ld==0 else -99
    sz = os.path.getsize(M+m)/1024/1024
    print(f"  {m:34s} {sz:6.1f} MB  {'✓' if it==0 else '✗ CMA 不够或碎片(%d)'%it}")
    r.release(); del r; gc.collect()
PYEOF

echo
echo "=== 8. 真推理（face_det，640x640，不传 core_mask）"
$APP/meta/penv/bin/python3 - <<'PYEOF' 2>&1 | grep -vE '^I RKNN|^W ' | sed 's/^/  /'
import os, numpy as np, time
from rknnlite.api import RKNNLite
M="/var/apps/%s/target/models/face_det.rk3568.rknn" % os.environ.get("APP_NAME","trim.ai-runtime-rk3566")
r = RKNNLite(verbose=False)
r.load_rknn(M)
if r.init_runtime() != 0:
    print("  ✗ init_runtime 失败"); raise SystemExit
x = np.random.randint(0,255,(1,640,640,3),dtype=np.uint8)
r.inference(inputs=[x])
t=time.time()
for _ in range(5): r.inference(inputs=[x])
print("  ✓ 推理成功，5 次平均 %.1f ms/次" % ((time.time()-t)*200))
r.release()
PYEOF
echo "  推理后 NPU 频率: $(cat /sys/class/devfreq/fde40000.npu/cur_freq 2>/dev/null)（应从 200MHz 升到 600MHz）"
fi

echo
echo "=== 9. ai_manager 日志最后几行"
tail -8 /usr/trim/logs/ai_manager/info.log 2>/dev/null | sed 's/^/  /'
