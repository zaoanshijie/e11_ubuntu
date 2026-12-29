# RKNPU 原型补丁（已落地，保留作历史记录）

对应评估文档：[../../12-外部仓库移植评估.md](../../12-外部仓库移植评估.md) §1；实施说明与实机验收见 [`../../13-NPU移植实施.md`](../../13-NPU移植实施.md)。

**2026-12-29 更新**：以下原型内容已等价落入正式代码——驱动源码在 `drivers/npu/rknpu/`（窗口补丁已合入 `src/rknpu_devfreq.c`），DTS 修改已写入 `dts/rk3566-e11.dts`，`DMABUF_HEAPS*` 已追加到 `configs/e11.config`；`rknn_bench.c` / `rknn_api.h` / `librknnrt-2.5.0-aarch64.so` 在 `drivers/npu/rknn/`。本目录文件仅作评估阶段对照，不再被构建脚本引用。

| 文件 | 用途 |
|---|---|
| `dts-npu.patch` | `dts/rk3566-e11.dts` 的 NPU 修改：`rknpu_mmu` 改为 v1 `rockchip,iommu`；删除 NPU OPP 节点的 `opp-supported-hw`；900/1000 MHz 档位禁用（上限 800 MHz） |
| `npu.config` | `configs/e11.config` 追加片段：开启 `DMABUF_HEAPS` / `SYSTEM` / `CMA`（librknnrt 需要 `/dev/dma_heap/system`） |
| `rknpu-6.18.70-window.patch` | 对 `w568w/rknpu-module` 的 `src/rknpu_devfreq.c`：为 6.18 的 `simple_ondemand` 设置 OPP 频率窗口，避免 `dvfs failed with (-22)` |

驱动基座：`https://github.com/w568w/rknpu-module`（commit `d54da0e`，GPLv2）；参考：`https://github.com/asovetov/rk3566-rknpu-mainline`（commit `0673621`）。注意 `asovetov` 的 `0002-iommu-per-device-ops.patch` 在 6.18.70 已包含，不需要重复应用。
