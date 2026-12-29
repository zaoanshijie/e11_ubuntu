#!/bin/sh
# 【备用】手动安装 AI 引擎。root 运行
#
# ⚠️ 优先走官方应用商店！手动装会让 ai_manager 的硬件识别/联动不生效
#    （实测它不认 RK NPU，自己去下载了 NVIDIA 运行时包）。
#    只在商店装不上时用，装完还要跑 register_ai_app.sh。
#
# 前置：NPU DTB 已打好（firmware/dtb_merge_npu.py），并且
#       已经用 appcenter-cli install trim.ai-runtime-rk3568 把包下载下来
#       （CLI 会卡在 wizard，没关系，包到手就行，可以 Ctrl-C）
#
# 为什么改名成 rk3566：
#   ai_manager 按 /proc/device-tree/compatible 得到 rk3566，
#   GetRknnRuntimeAppName 因此找 trim.ai-runtime-rk3566，
#   而商店只发 rk3568 的包（官方 desc 明确覆盖 RK3566/RK3568）。
set -u
A=${APP_NAME:-trim.ai-runtime-rk3566}
SRC=${SRC_DIR:-/vol1/appcenter-downloads/trim.ai-runtime-rk3568-1.0.1-tpk}
VOL=${VOL:-/vol1}
APP=/var/apps/$A
REAL=$VOL/@appcenter/$A

echo "=== 1. 检查源包"
[ -d "$SRC" ] || { echo "  ✗ $SRC 不存在。先 appcenter-cli install trim.ai-runtime-rk3568 把包拉下来"; exit 1; }
[ -f "$SRC/app.tgz" ] || { echo "  ✗ 没有 app.tgz"; exit 1; }
echo "  app.tgz: $(du -h "$SRC/app.tgz" | cut -f1)"
echo "  $VOL 可用: $(df -h $VOL | tail -1 | awk '{print $4}')"
echo "  ⚠ /tmp 是 tmpfs（约 985M），别往那解压"

echo
echo "=== 2. 建 6 个卷目录"
for d in @appcenter @appmeta @appdata @apptemp @appconf @apphome; do
  mkdir -p "$VOL/$d/$A"
done
echo "  ✓"

echo
echo "=== 3. 解压 app.tgz（2 GB，几分钟）"
rm -rf "$REAL"; mkdir -p "$REAL"
tar xzf "$SRC/app.tgz" -C "$REAL" 2>&1 | tail -3 | sed 's/^/  /'
ls -la "$REAL" | sed 's/^/    /'
du -sh "$REAL" | sed 's/^/    /'

echo
echo "=== 4. 建 /var/apps 结构（照抄官方应用的布局）"
rm -rf "$APP"; mkdir -p "$APP"
cp -a "$SRC/cmd" "$SRC/config" "$APP/"
cp -a "$SRC/ICON.PNG" "$SRC/ICON_256.PNG" "$SRC/manifest" "$APP/" 2>/dev/null
mkdir -p "$APP/wizard"
sed -i "s/trim\.ai-runtime-rk3568/$A/g" "$APP/manifest"
ln -sfn "$VOL/@appconf/$A"  "$APP/etc"
ln -sfn "$VOL/@apphome/$A"  "$APP/home"
ln -sfn "$VOL/@appmeta/$A"  "$APP/meta"
ln -sfn "$REAL"             "$APP/target"
ln -sfn "$VOL/@apptemp/$A"  "$APP/tmp"
ln -sfn "$VOL/@appdata/$A"  "$APP/var"
ls -la "$APP" | sed 's/^/    /'

echo
echo "=== 5. 改 cmd 里的路径并跑 install_callback"
sed -i "s#/var/apps/trim\.ai-runtime-rk3568#$APP#g" "$APP/cmd/"*
chmod +x "$APP/cmd/"*
bash "$APP/cmd/install_callback" 2>&1 | tail -8 | sed 's/^/  /'
echo "  --- 日志:"
tail -12 /tmp/$A.log /tmp/trim.ai-runtime-rk3568.log 2>/dev/null | tail -12 | sed 's/^/    /'

echo
echo "=== 6. 装完的验证"
ls -la /usr/lib/librknnrt.so 2>/dev/null | sed 's/^/  /' || echo "  ✗ librknnrt.so 没装上"
echo "  --- 模型:"
ls "$REAL/models/" 2>/dev/null | sed 's/^/    /'
echo "  --- pip 包数:"
"$REAL/penv/bin/python3" -m pip list 2>/dev/null | tail -n +3 | wc -l | sed 's/^/    /'

echo
echo "=== 7. 接下来必须做的"
echo "  1. sudo sh fix_paths_and_datavol.sh    # 补 meta 软链 + 设数据卷"
echo "  2. sudo sh register_ai_app.sh          # 注册进应用中心"
echo "  3. sudo sh verify_npu.sh               # 验证"
echo "  4. 清掉 wizard 残留: rm -rf $VOL/appcenter-downloads/.wizard-payload-*"
