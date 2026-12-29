# AI 引擎 / NPU 运维脚本

配套文档：[`docs/NPU打通记录.md`](../../docs/NPU打通记录.md)

> **先说结论：NPU DTB 打好之后，AI 引擎请走官方应用商店安装。**
>
> 手动安装我们完整跑通过（模型能加载、推理能上 600 MHz、官方服务能起），
> 但**联动不生效**：ai_manager 没认出 RK NPU，自己去下载了 NVIDIA 的运行时包。
> 绕过 wizard 就绕过了依赖注册、服务注册这些钩子。
>
> 所以这里的手动安装/注册脚本只作**备用方案和排查参考**，
> 诊断、验证、清理脚本在官方安装之后同样有用。

## 用法

**全部用 root 跑**（`sudo sh xxx.sh`），脚本内部不再提权，也不含任何密码。
默认应用名 `trim.ai-runtime-rk3566`，可用环境变量 `APP_NAME` 覆盖。

| 脚本 | 什么时候用 |
|---|---|
| `verify_npu.sh` | 刷完 NPU DTB、装完 AI 引擎后验证。含真推理实测 |
| `diag_ai_manager.sh` | ai_manager 不认设备时排查。`--trace-sql` 能抓它查的 kv key |
| `fix_paths_and_datavol.sh` | 修 `meta/penv` 软链 + 设 `setting-data-vol` |
| `manual_install_ai.sh` | 【备用】商店装不上时手动装 |
| `register_ai_app.sh` | 【备用】手动装完注册进应用中心，表结构自适应 |
| `remove_ai_runtime.sh` | 卸载清理，重装官方版之前跑 |
| `transfer_ai.sh` | 两台机器之间搬运已装好的引擎，省 2 GB 下载 |

## 常见症状对照

| 症状 | 看哪里 |
|---|---|
| 日志一直 `install patch ignore: dataVol not set` | `fix_paths_and_datavol.sh`，key 是 `setting-data-vol`，**值是卷 ID `1` 不是路径** |
| `ModuleNotFoundError: No module named 'cv2'` | venv 建在 `target/penv`，ai_manager 找 `meta/penv`，`fix_paths_and_datavol.sh` 补软链 |
| `The core_mask is only supported by ['RK3588','RK3576']` | RK3566 上别传 `core_mask` |
| `input size(307200) < model input size(1228800)` | face_det 输入是 **640×640**，不是 320×320 |
| `failed to malloc npu memory` / `__cma_alloc: alloc failed` | CMA 不够或碎片化，见下 |
| `Meet unsupported target type: 0xffffffff` + 段错误 | **你建了 `/dev/rknpu` 符号链接，删掉**。NPU 走 DRM，只要 `renderD128` |
| `Input/output error`、挂载参数出现 `emergency_ro` | USB 盘掉线，不是装错了。跑 `scripts/diag_usb_disk.sh` |

## CMA 决定模型能不能加载

NPU 要**连续物理内存**，cmdline 里 `cma=256M` 就是上限：

| 模型 | 大小 | 256M CMA 下 |
|---|---|---|
| face_genderage / face_det / face_rec | 0.7 / 8.4 / 83 MB | ✓ |
| img2vec_medium | 174 MB | 看当时碎片情况 |
| txt2vec_medium | 340 MB | ✗ |
| img2vec_large / txt2vec_large | 612 / 826 MB | ✗ |

**会随运行时间恶化**：实测一台跑 19 小时后 `CmaFree` 只剩 14 MB，
连能用的模型也加载不了。所以「昨天还行今天不行」先看 `grep CmaFree /proc/meminfo`。
