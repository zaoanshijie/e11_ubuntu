# RKNPU 原型补丁（理论阶段）

对应评估文档：[../../12-外部仓库移植评估.md](../../12-外部仓库移植评估.md) §1。

这些文件只在构建机上对 6.18.70 内核源码/DTB 做过编译验证，**未实机验证、未接入构建脚本**：

| 文件 | 用途 |
|---|---|
| `dts-npu.patch` | `dts/rk3566-e11.dts` 的 NPU 修改：`rknpu_mmu` 改为 v1 `rockchip,iommu`；删除 NPU OPP 节点的 `opp-supported-hw`；900/1000 MHz 档位禁用（上限 800 MHz） |
| `npu.config` | `configs/e11.config` 追加片段：开启 `DMABUF_HEAPS` / `SYSTEM` / `CMA`（librknnrt 需要 `/dev/dma_heap/system`） |
| `rknpu-6.18.70-window.patch` | 对 `w568w/rknpu-module` 的 `src/rknpu_devfreq.c`：为 6.18 的 `simple_ondemand` 设置 OPP 频率窗口，避免 `dvfs failed with (-22)` |

驱动基座：`https://github.com/w568w/rknpu-module`（commit `d54da0e`，GPLv2）；参考：`https://github.com/asovetov/rk3566-rknpu-mainline`（commit `0673621`）。注意 `asovetov` 的 `0002-iommu-per-device-ops.patch` 在 6.18.70 已包含，不需要重复应用。
