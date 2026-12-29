# NPU 移植实施：RKNPU 0.9.8 树外驱动 + RKNN 2.5.0 运行时

> 实施日期：2026-12-29（北京时间）
> 依据：[12-外部仓库移植评估.md](12-外部仓库移植评估.md) §1 与 §4 建议顺序第 1 步
> 来源：`w568w/rknpu-module`（commit `d54da0e`，rknpu 0.9.8，GPL-2.0）、`asovetov/rk3566-rknpu-mainline`（commit `0673621`）、Rockchip `rknn-toolkit2` 运行时与头文件
> 状态：**已入代码/构建脚本/文档，构建机（x86_64 + aarch64 交叉）编译与 DTB 校验通过；未连接实机、未刷写、未打 tag/发布**。实机验收步骤见 §6。

## 0. 结论摘要

| 项 | 落地内容 |
|---|---|
| 内核驱动 | `drivers/npu/rknpu/`：`Kbuild` + `src/`（8 个 `.c`、16 个头文件，约 7.2k 行，GPL-2.0 SPDX 头保留），已合入 6.18 devfreq 频率窗口修正 |
| 设备树 | `dts/rk3566-e11.dts`：`&rknpu_mmu` 改 v1 `rockchip,iommu`；删除 NPU OPP 全部 `opp-supported-hw`；`opp-900000000`/`opp-1000000000` 禁用（上限 800 MHz） |
| 内核配置 | `configs/e11.config` 追加 `CONFIG_DMABUF_HEAPS=y`、`CONFIG_DMABUF_HEAPS_SYSTEM=y`、`CONFIG_DMABUF_HEAPS_CMA=y`（原有 `CMA_SIZE_MBYTES=256` 保留） |
| 构建脚本 | `scripts/build-kernel.sh`：`make Image modules` 之后以 `M=drivers/npu/rknpu MO=.work/kernel/rknpu-build modules` 编译 `rknpu.ko`，校验 `version=0.9.8`/`license=GPL v2`/`vermagic=<kernelrelease>`，安装到 staging `lib/modules/<kver>/extra/rknpu.ko`，另输出 `out/rknpu.ko` |
| 用户态 | `drivers/npu/rknn/`：`librknnrt-2.5.0-aarch64.so`（sha256 `4b6cc575…70c0`）、`rknn_api.h`、`rknn_bench.c`；`scripts/build-rootfs.sh` 安装 `/usr/lib/librknnrt.so`、`/usr/include/rknn_api.h`，交叉编译 `/usr/local/bin/rknn_bench` |
| 开机加载 | `rootfs/overlay/etc/modules-load.d/rknpu.conf`（内容 `rknpu`），由 `systemd-modules-load` 在启动时加载 `extra/rknpu.ko` |
| CI | `kernel` job 增加 `rknpu.ko` 校验步骤与 artifact（`out/rknpu.ko`）；`rootfs` job 安装 `gcc-aarch64-linux-gnu libc6-dev-arm64-cross` 并校验 rootfs 内 NPU 文件；`release` job 把 `rknpu.ko` 纳入 Release 资产 |

## 1. 仓库内文件清单

```
drivers/npu/
├── README.md                                # 目录索引、许可与接入说明
├── rknpu/                                   # 树外内核模块（GPL-2.0）
│   ├── .gitignore                           # modules.order / Module.symvers / .tmp_versions
│   ├── Kbuild                               # obj-m := rknpu.o（8 个源文件）
│   ├── README.md                            # 来源、唯一本地修改、构建方法
│   └── src/                                 # 与 w568w/rknpu-module@d54da0e 一致，仅 rknpu_devfreq.c 加窗口块
└── rknn/                                    # 用户态运行时与冒烟工具
    ├── README.md                            # 来源/许可/使用/交叉编译命令
    ├── librknnrt-2.5.0-aarch64.so           # 8,189,368 B，SONAME librknnrt.so
    ├── rknn_bench.c                         # asovetov rknn_bench.c（MIT，加来源头注释）
    └── include/rknn_api.h                   # airockchip/rknn-toolkit2，36,524 B
rootfs/overlay/etc/modules-load.d/rknpu.conf # 开机 modprobe rknpu
docs/prototypes/rknpu/                       # 评估阶段原型补丁（保留作历史记录，已等价落入正式代码）
```

正式改动涉及：`configs/e11.config`、`dts/rk3566-e11.dts`、`scripts/build-kernel.sh`、`scripts/build-rootfs.sh`、`.github/workflows/build.yml`、`THIRD-PARTY-NOTICES.md`、`README.md`、`drivers/README.md`、`docs/00/02/06/07/12`、`docs/release-notes/v0.1.8.md`。

## 2. 实现要点

### 2.1 驱动与 6.18 兼容

- 主线 6.18.70 **没有** RK3566 vendor ABI 的 NPU 驱动（`drivers/accel/rocket` 仅 RK3588 且 ABI 不同），用户态 `librknnrt` 需要 `rockchip,rk3568-rknpu` 的 DRM 节点（`renderD*`）与其 ioctl，因此必须树外模块。
- 6.18.70 的 `drivers/iommu/rockchip-iommu.c` 已经是 per-device ops（`iommu->rk_ops = of_device_get_match_data(dev)`，`"rockchip,iommu"` → v1，`"rockchip,rk3568-iommu"` → v2），`asovetov` 的 `0002-iommu-per-device-ops.patch` **无需应用**；NPU MMU 在 DTS 里直接改回 v1 `compatible = "rockchip,iommu"`。
- `w568w/rknpu-module@d54da0e` 已包含 6.18 的大部分兼容（`simple_ondemand`、`df->data=NULL`、条件包含 `devfreq-governor.h`），仅缺 devfreq 频率窗口：6.18 的 `simple_ondemand` 需要 `scaling_min_freq/scaling_max_freq`，否则每次轮询 `devfreq_recommended_opp()` 返回 `-EINVAL`，内核日志刷 `dvfs failed with (-22) error`。已在 `src/rknpu_devfreq.c` 的 `devm_devfreq_add_device()` 之后从 OPP 表取最小/最大频率写入窗口（`devfreq range: 200000000-800000000 Hz`），补丁内容见 `docs/prototypes/rknpu/rknpu-6.18.70-window.patch`。
- 模块通过 `MODULE_DEVICE_TABLE(of, rknpu_of_match)` 暴露 OF alias，同时由 `modules-load.d` 显式加载；`vermagic` 由构建脚本与本次 `kernelrelease` 强制比对，杜绝复用旧 `.ko`。

### 2.2 设备树要点（`dts/rk3566-e11.dts`）

| 修改 | 原因 |
|---|---|
| 删除 `/npu-opp-table/opp-{200,300,400,600,700,800}000000` 的 `opp-supported-hw` | 主线 OPP core 在 `dev_pm_opp_set_supported_hw()` 未被调用时直接过滤掉带该属性的 OPP；rknpu 只调用 `devm_pm_opp_of_add_table()`，否则 `no supported OPPs` / probe `-ENOENT`（与 GPU panfrost 同类问题） |
| `opp-900000000`、`opp-1000000000` 设 `status = "disabled"`（并删其 `opp-supported-hw`） | RK3566 NPU 已验证上限 800 MHz；E11 `vdd_npu`（RK809 DCDC_REG4，500–1350 mV，初值 900 mV）可调压，800 MHz 档位要求 925 mV，由驱动 devfreq 按 OPP 调压 |
| `&rknpu_mmu { compatible = "rockchip,iommu"; status = "okay"; }` | RK3566 NPU MMU 为 IOMMU v1（32-bit DTE），`rk3568-npu.dtsi` 误写为 v2 `rockchip,rk3568-iommu` |

已有且保留的节点属性：`&rknpu` 的 `interrupt-names = "npu_irq"`、`rknpu-supply = <&vdd_npu>`、`status = "okay"`、`iommus = <&rknpu_mmu>`、`power-domains = <&power RK3568_PD_NPU>`、`clocks`（`scmi_clk 2` + `CLK_NPU`/`ACLK_NPU`/`HCLK_NPU`）、`assigned-clocks`/`assigned-clock-rates = <600000000>`、`resets`；`&bus_npu` 为 `okay`；`&otp` 的 `npu_opp_info` 由 `rk3568-npu.dtsi` 提供。

### 2.3 内核配置（`configs/e11.config`）

```ini
CONFIG_DMABUF_HEAPS=y
CONFIG_DMABUF_HEAPS_SYSTEM=y
CONFIG_DMABUF_HEAPS_CMA=y
```

`librknnrt` 通过 `/dev/dma_heap/system` 申请缓冲区；`CONFIG_DMA_CMA=y` 与 `CONFIG_CMA_SIZE_MBYTES=256` 原配置已具备。合并后 `.config` 实测生效（见 §3）。

### 2.4 构建与打包流程

`scripts/build-kernel.sh full` 新增顺序：

1. `make Image modules`（生成完整 `Module.symvers`）
2. `make -j$(nproc) ARCH=arm64 CROSS_COMPILE=… M=$ROOT/drivers/npu/rknpu MO=$WORK/rknpu-build modules`（`MO=` 输出目录在 `.work/kernel/rknpu-build`，仓库源码目录不留 `.o/.ko/.cmd`）
3. 校验 `rknpu.ko` 的 `version=0.9.8`、`license=GPL v2`、`vermagic` 首段等于 `make kernelrelease`（6.18.70）；失败直接中止
4. 复制到 `$STAGE/modules/lib/modules/$KVER/extra/rknpu.ko` 与 `$OUT/rknpu.ko`
5. 打包 `e11-kernel-6.18.70.tar.zst`；`e11-kernel-6.18.70.sha256` 增加 `rknpu.ko`
6. `dtb` only 模式不编译模块（保持 3 分钟级快速校验）

`scripts/build-rootfs.sh` 在 chroot 装包完成后：

1. 校验 `drivers/npu/rknn/librknnrt-2.5.0-aarch64.so` SHA256 `4b6cc575bedf8952b13db4b1190fa3b3d2ac213f00be774ff6ccd19d651970c0`
2. 安装 `/usr/lib/librknnrt.so`、`/usr/include/rknn_api.h`
3. `aarch64-linux-gnu-gcc -O2 -Wall -Wextra … -L drivers/npu/rknn -l:librknnrt-2.5.0-aarch64.so -Wl,--allow-shlib-undefined` 编译 `rknn_bench` 并安装 `/usr/local/bin/rknn_bench`
   - 需要 `gcc-aarch64-linux-gnu` + `libc6-dev-arm64-cross`（后者对前者仅为 Recommends，`--no-install-recommends` 安装时须显式加上；CI rootfs job 已加）
   - `--allow-shlib-undefined`：`librknnrt.so` 的 `DT_NEEDED` 含 `libstdc++.so.6`，仅装 C 交叉编译器（`gcc-aarch64-linux-gnu`）的构建机可能缺 aarch64 libstdc++；放行共享库内部未解析符号，运行时由设备 `/usr/lib/libstdc++.so.6` 提供
4. 校验 `/etc/modules-load.d/rknpu.conf` 含 `rknpu`，四个文件均存在
5. `rootfs-manifest.txt` 增加 `rknn_runtime`、`rknn_runtime_sha256`、`rknn_bench`、`rknpu_autoload`

`scripts/build-image.sh` 无需改动：内核 tar 中的 `extra/rknpu.ko` 随模块目录整体注入 rootfs，`depmod -a 6.18.70` 生成 `modules.dep/modules.alias`，`update-initramfs` 照旧。设备上 `/etc/modules-load.d/rknpu.conf` 由 `systemd-modules-load.service` 在系统启动早期执行 `modprobe rknpu`。

发布：`kernel` job 新增 `校验树外 NPU 模块` 步骤并把 `out/rknpu.ko` 放进 `e11-kernel` artifact；`release` job 复制到 Release 资产（v0.1.8 起资产数 30 → 31，新增 `rknpu.ko`）。

## 3. 构建机验证记录（2026-12-29，x86_64 Ubuntu 24.04 + aarch64 GCC 15.2，未连接实机）

环境：`vm@192.168.15.114`，4 vCPU / 7 GB，6.18.70 源码树（`modules_prepare` 已完成），交叉工具链解压在 `~/e11_npu/tc`。

| 验证项 | 结果 |
|---|---|
| `KERNEL_SRC=… build-kernel.sh dtb`（正式脚本 + 修改后的 DTS/配置） | ✅ `rk3566-e11.dtb` 133,429 B（原 v0.1.7 为 133,606 B）；`dtc` 反编译仅上游既有 2 条 `unique_unit_address` 告警 |
| DTB 属性核对（`fdtget`） | ✅ `/iommu@fde4b000` `compatible="rockchip,iommu"`、`status="okay"`；`/npu@fde40000` `status="okay"`、`interrupt-names="npu_irq"`；`/npu-opp-table/opp-{200..800}000000` 均无 `opp-supported-hw`、状态 ok；`opp-900000000`/`opp-1000000000` `status="disabled"` |
| `.config`（defconfig + `configs/e11.config` + `olddefconfig`） | ✅ `CONFIG_DMABUF_HEAPS=y`、`CONFIG_DMABUF_HEAPS_SYSTEM=y`、`CONFIG_DMABUF_HEAPS_CMA=y`、`CONFIG_DMA_CMA=y`、`CONFIG_CMA_SIZE_MBYTES=256` |
| `rknpu.ko` 编译（`M=drivers/npu/rknpu MO=… modules`） | ✅ 8 个源文件全部编译链接通过；源目录无 `.o/.ko/.cmd` 残留；`modinfo`：`version 0.9.8`、`license GPL v2`、`vermagic 6.18.70 SMP preempt mod_unload aarch64`（`Module.symvers` 缺失的未解析符号仅 modpost 警告，完整内核构建后由脚本的 vermagic/版本校验兜底） |
| `rknn_bench.c` 交叉编译 | ✅ `-O2 -Wall -Wextra` 零告警；链接产物 `ELF64 AArch64` PIE，`DT_NEEDED` 含 `librknnrt.so`、`libc.so.6`；`rknn_api.h` 与 `librknnrt 2.5.0` 编译通过 |
| 完整 `build-kernel.sh full`（Image + 全量 modules + 树外模块 + 打包） | ✅ 在 114 上从 `modules_prepare` 树完整跑通（22 分 52 秒，4 核）：`Image` 46,762,496 B、1,437 个 `.ko`（含 `extra/rknpu.ko`）；`rknpu.ko` 509,848 B、sha256 `272cc93b…f771`；`rk3566-e11.dtb` 133,429 B、sha256 `e72fd666…645f7`；`e11-kernel-6.18.70.tar.zst` 95,600,752 B、sha256 `3610093b…5ebed`；tree 内 `extra/rknpu.ko` 已核对；源码目录无构建残留 |
| rootfs 构建（chroot qemu + gcc-aarch64-linux-gnu） | 未在构建机跑整轮（rootfs 约 25 分钟，留待 CI/本地）；脚本新增段已按同一命令手工编译链接验证 |

### 3.1 完整内核构建实测（构建机 114，2026-12-29）

- 命令：`KERNEL_SRC=$HOME/e11_npu/src OUT=$HOME/npu_port/out WORK=$HOME/npu_port/work bash scripts/build-kernel.sh full`（x86_64 4 核 + aarch64 GCC 15.2；6.18.70 源码树先做过 `defconfig + e11.config + modules_prepare`）。
- 结果：正常退出，关键日志：

```
[build-kernel] 编译树外模块 rknpu（rknpu 0.9.8，M=…/drivers/npu/rknpu）
  CC [M]  src/rknpu_drv.o … src/rknpu_devfreq.o
  LD [M]  rknpu.ko
[build-kernel] rknpu.ko 校验通过: version=0.9.8 license=GPL v2 vermagic=6.18.70 SMP preempt mod_unload aarch64
[build-kernel] 打包 out/e11-kernel-6.18.70.tar.zst
[build-kernel] 完成: Image=46762496 bytes, modules=1437 个（含 rknpu.ko）
```

- 产物（`~/npu_port/out`）：

| 文件 | 大小 | SHA256 |
|---|---:|---|
| `rknpu.ko` | 509,848 B | `272cc93b286d917ed8a6afc0b100ed86b6d9208343cb5e0637aa95e423b7f771` |
| `rk3566-e11.dtb` | 133,429 B | `e72fd666f649fb89fd7e3c58e3eb1fa5576896f1d24a217ff028b6b6ec6645f7` |
| `e11-kernel-6.18.70.tar.zst` | 95,600,752 B | `3610093b22a4fda8044f94ec166b14ba6c2eaba56303742a0bd9eca80b15ebed` |
| `e11-kernel.config` | 319,233 B | `511992210540d834981cc73b5cf57620ccefa734afd7aff1c1e60b5380b38a97` |

- 校验：`modinfo rknpu.ko` → `version 0.9.8`、`license GPL v2`、`vermagic 6.18.70 SMP preempt mod_unload aarch64`；tar 列表含 `./modules/lib/modules/6.18.70/extra/rknpu.ko`；`grep CONFIG_DMABUF_HEAPS` = `y/y/y`；`drivers/npu/rknpu/` 源码目录无 `.o/.ko/.cmd/modules.order/Module.symvers` 残留。
- 说明：该 `Image` 大小（46.7 MB）与 CI 构建（GCC 13，约 55 MB）不同属工具链差异；`rknpu.ko` 因本次带完整 `Module.symvers` 编译，比评估阶段原型（无 `Module.symvers`，508,816 B）略有差异，属预期。
- **CI 构建（`push main` / tag）与 rootfs 整轮构建、实机验证尚未执行**；完成后在本节文末追加记录。

## 4. 许可与再分发

| 组件 | 来源 | 许可 | 说明 |
|---|---|---|---|
| `drivers/npu/rknpu/` 内核模块 | `w568w/rknpu-module` commit `d54da0e`（Rockchip rknpu 0.9.8 移植）；`asovetov/rk3566-rknpu-mainline` commit `0673621` 的 6.18 修正 | GPL-2.0（每个源文件保留 SPDX `GPL-2.0` 头） | 随内核模块分发须遵守 GPL-2.0 源码提供义务；源码已在本仓库 |
| `librknnrt-2.5.0-aarch64.so` | `asovetov/rk3566-rknpu-mainline` `artifacts/`；原始为 Rockchip RKNN Toolkit2 Linux aarch64 runtime | Rockchip 预编译二进制（版权归 Rockchip Electronics Co., Ltd.） | 仅原样附带以便离线构建；若公开发布需确认 Rockchip 再分发条款，或删除该文件并让使用者自行获取 |
| `rknn_api.h` | `airockchip/rknn-toolkit2` `master` `rknpu2/runtime/Linux/librknn_api/include/` | Rockchip 头文件（版权归 Rockchip Electronics Co., Ltd.） | 未修改 |
| `rknn_bench.c` | `asovetov/rk3566-rknpu-mainline` `scripts/rknn_bench.c` | MIT（Copyright (c) 2026 Anton Sovetov） | 仅加来源头注释 |

`THIRD-PARTY-NOTICES.md` 已同步追加以上条目。

## 5. 与旧 fnOS 方案（`docs/NPU打通记录.md`）的差异

- 旧方案在 fnOS 6.18.18 上用 vendor 提供/搬来的 `rknpu.ko` + 修改 DTB（补 NPU 节点、power-domain@6、用 `pwm-regulator` 冒充 `rknpu-supply`）、**无 IOMMU**、频率上限 600 MHz；本工程直接使用上游 `rk3568-npu.dtsi` 的 NPU 节点，`vdd_npu` 是真实可调压 RK809 DCDC_REG4，开启 IOMMU v1，OPP 200–800 MHz。
- 旧方案踩过的「不要创建 `/dev/rknpu` 符号链接」仍适用：本驱动走 DRM render 节点，`librknnrt` 优先找 `/dev/rknpu` 时若其为错误符号链接会段错误。
- 旧方案的 CMA 256 MB 限制同样适用：2 GB 内存下 `cma=256M`，大模型（>~250 MB 连续内存）会加载失败，属内存约束而非驱动问题。

## 6. 实机验收步骤（待执行）

前置：设备已刷入含本改动的镜像（或系统内更新内核/DTB/模块/rootfs 文件），设备无其他 NPU 占用进程。

```bash
# 1) 模块加载与 probe
lsmod | grep rknpu
modinfo rknpu | grep -E '^(version|license|vermagic):'   # 0.9.8 / GPL v2 / 6.18.70 ...
dmesg | grep -iE 'rknpu|scmi|rk_iommu|fde40000|fde4b000'
# 期望：rknpu iommu is enabled, using iommu mode
#       devfreq range: 200000000-800000000 Hz
#       [drm] Initialized rknpu 0.9.8 for fde40000.npu on minor N
#       （可能有无害的 error -EBUSY: can't request region ... 0xfde4b000，见 §7）
ls -l /dev/dri/ /dev/dri/by-path/ | grep -E 'npu|render'
cat /sys/kernel/debug/rknpu/version                         # RKNPU driver: v0.9.8
cat /sys/class/devfreq/fde40000.npu/available_frequencies   # 200/297/400/600/700/800 MHz
cat /sys/class/devfreq/fde40000.npu/cur_freq

# 2) SCMI 时钟（第一风险点）
dmesg | grep -i scmi
ls /sys/kernel/debug/clk/ | grep -i scmi                    # 需有非 0 的 SCMI clk

# 3) 用户态运行时
ls -l /usr/lib/librknnrt.so /usr/local/bin/rknn_bench /usr/include/rknn_api.h /etc/modules-load.d/rknpu.conf
ldd /usr/local/bin/rknn_bench | grep -E 'rknn|not found'
ls -l /dev/dma_heap/                                        # system / cma

# 4) 推理冒烟（模型自备：resnet18_for_rk3566_rk3568.rknn 或相机项目的 yolov8n_rk3566.rknn）
echo performance | sudo tee /sys/class/devfreq/fde40000.npu/governor
cat /sys/class/devfreq/fde40000.npu/cur_freq                # 800000000
rknn_bench /path/to/model.rknn 30
# 期望：librknnrt: 2.5.0 / driver: 0.9.8；resnet18 224 每帧约 9-35 ms 量级（取决于 governor/频率）
# 检查 dmesg 无周期性 'dvfs failed with (-22)' 与 job timeout

# 5) 回归
ls /dev/dri/card* /dev/dri/renderD*                         # panfrost 与显示节点仍存在
cat /sys/class/drm/card*-DSI-1/status                       # 内屏仍 connected（card 序号可能后移）
free -m; cat /proc/meminfo | grep -i cma
```

**判定通过**：`rknpu` 绑定 `fde40000.npu`、IOMMU enabled、devfreq 6 档可用、`rknn_bench` 输出 `driver: 0.9.8` 且无 `-22`/超时；显示与 panfrost 正常。

## 7. 已知风险与未验证项

1. **SCMI 时钟（上板第一验证点）**：驱动 `clocks` 首项是 `<&scmi_clk 2>`，依赖 vendor BL31 的 `arm,scmi-smc` 协议；若主线 `arm-scmi` probe 失败或时钟为 0，`rknpu` probe 会失败。届时先看 `dmesg | grep -i scmi`。
2. **IOMMU v1**：6.18.70 已确认 per-device ops 源码；实机需确认 `Adding to iommu group` 与 `rknpu iommu is enabled, using iommu mode`，且无 IOMMU fault。若出现 page fault 可临时在 DTS 将 `&rknpu_mmu` 置 `disabled` 退回 non-IOMMU 模式验证（驱动 `of_device_is_available()` 自动降级）。
3. **`reg` 区间重叠**：`rk3568-npu.dtsi` 的 `&rknpu` `reg = <0xfde40000 0x10000>` 覆盖 MMU 寄存器窗口 `0xfde4b000`；驱动对 `-EBUSY` 会回退 `devm_ioremap`，预计仅打印一条 `can't request region` 错误日志（asovetov 记录为无害）。若需消除可将 `&rknpu` 的 `reg` 收窄为 `0x0 0xfde40000 0x0 0xb000`（**未验证**，暂不改）。
4. **DRM 节点序号变化**：加入 rknpu 后 `/dev/dri/card*`/`renderD*` 序号可能变化（旧 fnOS 上 NPU 抢到 `card0`）；脚本与文档不要写死 `renderD128`，应使用 `/dev/dri/by-path/platform-fde40000.npu-render` 或按 driver 名查找。
5. **`librknnrt 2.5.0` 与模型版本**：相机项目/旧 fnOS 使用 2.3.2 转换的模型；2.5.0 加载旧 `.rknn` 的兼容性需实机用具体模型验证。
6. **`librknnrt` 再分发**：见 §4；公开仓库保留该二进制前请确认许可，或删除后自行从 RKNN Toolkit2 获取。
7. **未验证**：全部实机项（probe、SCMI、IOMMU、devfreq 调频、推理时延、与 panfrost/显示共存）；CI 新一轮构建结果（v0.1.8 尚待提交/触发；构建机已完整跑通 `build-kernel.sh full`，rootfs 整轮未跑）。
8. **非本版范围**：硬件视频编码（VEPU/rkvenc）、摄像头 GC2083/rkcif/PDM/SPI3 云台、Edge Camera 应用层重建，见 `docs/12` §2–§4。

## 8. 回退方法

- **不加载模块即可完全回退**：`sudo rm /etc/modules-load.d/rknpu.conf`（或注释 `rknpu`）并 `sudo modprobe -r rknpu`，重启后 NPU 不参与；内核/DTB 的 NPU 节点改动对显示、GPU、网络无影响。
- **系统内更新回退**：用旧 `Image`、`rk3566-e11.dtb`、`/lib/modules/<kver>/extra/rknpu.ko`（删除即可）还原；`out/rknpu.ko` 与内核 tar 解压后独立可替换。
- **整版回退**：刷回 v0.1.7 的 `e11-boot.ext4` / rootfs（NPU 文件为新增，不修改既有系统文件）。
- 备份与刷机通用流程见 [`07-验证与回退.md`](07-验证与回退.md) 与 [`08-分区与刷机流程.md`](08-分区与刷机流程.md)。
