#!/bin/sh
# =====================================================================
#  E11 摄像头驱动移植补丁集（Rockchip develop-6.12 -> fnOS 6.18）
#
#  每次重新解包后跑一遍： sh patch_camera.sh
#  补丁都是幂等的（sed 找不到就不改）。
# =====================================================================
set -e
cd /tmp/camera-drv
ISP=drivers/media/platform/rockchip/isp

echo "=== 补丁 1: cma-sg -> dma-sg"
echo "    fnOS 没有 CONFIG_CMA，也没有 Rockchip 私有 rk-dma-heap"
echo "    （kallsyms 里 rk_dma_heap 命中 0）。"
echo "    驱动 hw.c 里 is_dma_sg_ops 恒为 true，capture_v21.c 只调"
echo "    vb2_dma_sg_plane_desc()（标准 API），从不调 cma-sg 专有函数，"
echo "    换 memops 指针即可，语义等价。"
sed -i '/#include <media\/videobuf2-cma-sg.h>/d' "$ISP/hw.c"
sed -i 's/&vb2_cma_sg_memops/\&vb2_dma_sg_memops/' "$ISP/hw.c"
grep -n 'videobuf2-dma-sg.h\|videobuf2-cma-sg.h\|mem_ops = ' "$ISP/hw.c" | sed 's/^/      /'

echo
echo "=== 补丁 2: devm_reset_control_array_get 签名变化"
echo "    Rockchip 6.12: devm_reset_control_array_get(dev, shared, optional)"
echo "    mainline 6.18: devm_reset_control_array_get(dev, enum reset_control_flags)"
echo "    原参数 (false, false) = 非共享 + 非可选 = RESET_CONTROL_EXCLUSIVE"
echo "    调用方本来就用 IS_ERR() 判空并置 NULL，行为不变。"
sed -i 's/devm_reset_control_array_get(dev, false, false)/devm_reset_control_array_get(dev, RESET_CONTROL_EXCLUSIVE)/' "$ISP/hw.c"
grep -n 'devm_reset_control_array_get' "$ISP/hw.c" | sed 's/^/      /'

echo
echo "=== 补丁 3: v4l2_async_notifier_clr_unready_dev 已被 6.18 移除"
echo "    6.18 的 media/v4l2-async.h 和 Module.symvers 里都没有这个符号。"
echo "    它只被调试用的 module_param(clr_unready_dev) 调用，"
echo "    作用是清掉 notifier 里未就绪的 subdev 便于重新 probe。"
echo "    这里把函数体改成 no-op，保留 module_param 不动别的代码。"
python3 - "$ISP/dev.c" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = """	mutex_lock(&rkisp_dev_mutex);
	list_for_each_entry(isp_dev, &rkisp_device_list, list)
		v4l2_async_notifier_clr_unready_dev(&isp_dev->notifier);
	mutex_unlock(&rkisp_dev_mutex);

	return 0;"""
new = """	/* v4l2_async_notifier_clr_unready_dev() 在 6.18 已被移除，
	 * 这个调试用 module_param 退化为 no-op。
	 */
	return 0;"""
if old in s:
    s = s.replace(old, new)
    open(p, 'w', encoding='utf-8').write(s)
    print("      已替换函数体")
elif 'v4l2_async_notifier_clr_unready_dev' in s:
    print("      !! 文本不匹配但符号还在，需要人工看")
    sys.exit(1)
else:
    print("      已是 no-op，跳过")
PY
grep -n 'v4l2_async_notifier_clr_unready_dev\|clr_unready' "$ISP/dev.c" | sed 's/^/      /' || echo "      (符号已清)"

echo
echo "=== 补丁 4: MODULE_IMPORT_NS 参数要加引号"
echo "    6.12: #define MODULE_IMPORT_NS(ns) MODULE_INFO(import_ns, __stringify(ns))"
echo "    6.18: #define MODULE_IMPORT_NS(ns) MODULE_INFO(import_ns, ns)"
echo "    ns 现在必须是字符串字面量，否则报 expected ',' or ';' before ..."
sed -i 's/MODULE_IMPORT_NS(DMA_BUF)/MODULE_IMPORT_NS("DMA_BUF")/' "$ISP/dev.c"
sed -i 's/MODULE_IMPORT_NS(VFS_internal_I_am_really_a_filesystem_and_am_NOT_a_driver)/MODULE_IMPORT_NS("VFS_internal_I_am_really_a_filesystem_and_am_NOT_a_driver")/' "$ISP/dev.c"
grep -n 'MODULE_IMPORT_NS' "$ISP/dev.c" | sed 's/^/      /'

echo
echo "=== 补丁状态"
echo "  1. hw.c : vb2_cma_sg_memops  -> vb2_dma_sg_memops"
echo "  2. hw.c : reset array get    -> RESET_CONTROL_EXCLUSIVE"
echo "  3. dev.c: clr_unready_dev    -> no-op（6.18 已移除该 API）"
echo "  4. dev.c: MODULE_IMPORT_NS   -> 加引号（6.18 去掉 __stringify）"
