# drivers/npu/ — RK3566 NPU（RKNPU）驱动与 RKNN 运行时

主线 6.18 内核没有 RK3566 的 vendor ABI NPU 驱动（`drivers/accel/rocket` 仅支持 RK3588），
因此 NPU 以**树外内核模块 + 预编译用户态运行时**的方式接入本工程：

| 目录 | 内容 | 许可 / 来源 |
|---|---|---|
| `rknpu/` | `rknpu` 0.9.8 树外内核模块（`Kbuild` + `src/`，8 个 `.c`、约 7.2k 行）；对 6.18 的 devfreq 频率窗口修正已直接合入 `src/rknpu_devfreq.c` | GPL-2.0；基座 `w568w/rknpu-module`（commit `d54da0e`），参考 `asovetov/rk3566-rknpu-mainline`（commit `0673621`） |
| `rknn/` | 用户态：`librknnrt-2.5.0-aarch64.so`、`rknn_api.h`、`rknn_bench.c`（最小推理冒烟） | 运行库/头文件为 Rockchip 预编译/发布物；`rknn_bench.c` 为 MIT（asovetov）；详见 `THIRD-PARTY-NOTICES.md` |

接入方式（由 `scripts/build-kernel.sh` / `scripts/build-rootfs.sh` 自动完成）：

- 内核构建在 `make Image modules` 之后以 `M=drivers/npu/rknpu MO=… modules` 编译出 `rknpu.ko`，校验 `version=0.9.8`、`license=GPL v2`、`vermagic=<内核版本>` 后安装到 staging 的 `lib/modules/<kver>/extra/rknpu.ko`，并输出 `out/rknpu.ko`；
- 设备树修改在 `dts/rk3566-e11.dts`（`rknpu_mmu` 改 v1 `rockchip,iommu`、删除 NPU OPP 的 `opp-supported-hw`、900/1000 MHz 档位禁用、上限 800 MHz）；
- 内核配置在 `configs/e11.config` 追加 `CONFIG_DMABUF_HEAPS{,_SYSTEM,_CMA}=y`（`librknnrt` 需要 `/dev/dma_heap/system`）；
- rootfs 由 `build-rootfs.sh` 安装 `/usr/lib/librknnrt.so`、`/usr/include/rknn_api.h`、交叉编译的 `/usr/local/bin/rknn_bench`，并在 overlay 中通过 `/etc/modules-load.d/rknpu.conf` 开机加载 `rknpu`。

完整说明、验证清单与风险见 [`docs/13-NPU移植实施.md`](../../docs/13-NPU移植实施.md)。
