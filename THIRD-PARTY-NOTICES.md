# 第三方来源与许可证说明

RC5 标签剔除了历史整包，下表成品引导区镜像一行仅为历史来源。RC5 的 U-Boot、rkbin 版本、授权及构建入口见 docs/uboot-rc5-tests.md 和附件 licenses/。

| 组件 | 来源 | 版本 / 引用 | 许可证 | 说明 |
|---|---|---|---|---|
| 主线 6.18 内核源码 | `https://github.com/ophub/linux-6.18.y` | commit `0c57f6dbefdd68d9fcef7ef2818e335d24b2fd99`（Makefile 6.18.70） | GPL-2.0 | 构建时下载 tarball，不提交进仓库 |
| CX3566-Z 设备树基线 | 上述内核 `arch/arm64/boot/dts/rockchip/rk3566-cx3566-z.dts` | 同上 | (GPL-2.0+ OR MIT) | `dts/rk3566-e11.dts` 在其基础上按 E11 硬件修改，保留原版权头 |
| Ubuntu Base rootfs | `https://cdimage.ubuntu.com/ubuntu-base/releases/24.04/release/` | `ubuntu-base-24.04.5-base-arm64.tar.gz`，SHA256 `a91d5a93010193712d346d761372b7c9db6dfcf093893161c64ca107f05914f2` | 各软件包各自许可证（Ubuntu main/universe） | 构建时下载；生成的 rootfs 包含 Ubuntu 软件包 |
| 面板 / 背光驱动 | 旧 E11 项目 `firmware/panel-drv/` | `e11_panel.c`、`e11_backlight.c` | GPL-2.0 | 作者自写，SPDX 头保留 |
| ACM8623 音频驱动 | 旧 E11 项目 `firmware/audio-drv/` | `acm8623.c` | GPL-2.0 | 作者按 ACM8625P 手册第 13 章手写 |
| 摄像头驱动与 DTS 片段 | 旧 E11 项目 `firmware/camera57/` | `e11gc.c`、`rkcif-*`、`dw-mipi-csi2rx.c`、`camclock.c`、`vipower.c`、`*.dtsi` | GPL-2.0（`rkcif`/`dw-mipi-csi2rx` 源自 Linux 主线） | RC8 使用仓库内 regs.h 与 drivers/camera，模块仅供实验 |
| RTL8822ES WiFi 驱动 | `https://github.com/Cohen0415/rtl8822cs-driver` | 文档记录分支 `RTL8822ES_RTL8822CS-VE_WiFi_linux_v6.1-20260513` | Realtek 官方许可（随源码） | RC8 从 73e2a48b7632eeb9a78195d328e1fae39d9fc8ef 的 rtl8822cs 构建，驱动及 hal8822e_fw.c 声明 GPL-2.0，见源码包及 drivers/wifi/prepare-618.py。未加入独立 firmware 目录 |
| 成品引导区镜像 | 旧 E11 项目 `yuanyiHY/AIUniBOX-E11-fnos` 的 `images/cx3566z_boot_0x40_to_32mb.bin` | SHA256 `ae9e311a19c97bc8cfccbc5084186f3d395f72e03dc0769bc52a625215347d53`（32 MiB） | 原厂/上游（含 Rockchip Loader 与 U-Boot，U-Boot 为 GPL-2.0 等） | 与上游 `ophub/u-boot` `cx3566-z` 的 `idbloader` + `u-boot.itb` 一致；仅原厂安卓机首次转换写 `0x00000040`，本仓库不修改 |
| RKNPU 树外内核模块 `drivers/npu/rknpu/` | `https://github.com/w568w/rknpu-module` commit `d54da0e`（Rockchip `rknpu` 0.9.8 主线移植）；6.18 devfreq 频率窗口修正参考 `https://github.com/asovetov/rk3566-rknpu-mainline` commit `0673621` | rknpu 0.9.8，8 个 `.c` + 头文件，`src/rknpu_devfreq.c` 有本地修改 | GPL-2.0（每个源文件保留 SPDX 头） | 随本仓库源码提供；构建进内核模块 `rknpu.ko` 时遵守 GPL-2.0 源码义务；见 `drivers/npu/rknpu/README.md` |
| RKNN 运行时 `drivers/npu/rknn/librknnrt-2.5.0-aarch64.so` | `https://github.com/asovetov/rk3566-rknpu-mainline` `artifacts/`（commit `0673621`），原始为 Rockchip RKNN Toolkit2 Linux aarch64 runtime | 2.5.0，8,189,368 B，SHA256 `4b6cc575bedf8952b13db4b1190fa3b3d2ac213f00be774ff6ccd19d651970c0` | Rockchip 预编译二进制（版权归 Rockchip Electronics Co., Ltd.） | RC8 公开镜像不安装 RKNN 用户态。私有选配时安装到 rootfs `/usr/lib/librknnrt.so`；再分发前请确认 Rockchip 许可，或删除该文件由使用者自备 |
| RKNN 头文件 `drivers/npu/rknn/include/rknn_api.h` | `https://github.com/airockchip/rknn-toolkit2`（`master`，`rknpu2/runtime/Linux/librknn_api/include/rknn_api.h`） | 36,524 B，2026-12-29 拉取 | Rockchip 头文件（版权头为 Rockchip Electronics Co., Ltd.） | 未修改；安装到 rootfs `/usr/include/rknn_api.h` |
| `rknn_bench.c` 推理冒烟工具 | `https://github.com/asovetov/rk3566-rknpu-mainline` `scripts/rknn_bench.c`（commit `0673621`） | 仅添加来源头注释 | MIT（Copyright (c) 2026 Anton Sovetov） | 交叉编译为 `/usr/local/bin/rknn_bench`；见 `drivers/npu/rknn/README.md` |
| Ubuntu / systemd / 其他软件包 | Ubuntu 24.04 仓库 | — | 各自许可证 | 仅通过 apt 安装到 rootfs 镜像 |
| zstd Windows 工具（Release 附件） | `https://github.com/facebook/zstd/releases/tag/v1.5.6` | `zstd-v1.5.6-win64.zip`（SHA256 `7b4eff6719990e38aca93a4844c2e86a1935090625c4611f7e89675e999c56cc`） | BSD-3-Clause（见 `tools/windows/zstd-LICENSE.txt`） | Release job 下载后打入 `e11-usb-flasher-<tag>.zip`，仅随 Release 分发；不提交二进制到仓库 |

> 若需再分发本仓库构建产物（内核、rootfs、镜像），请一并遵守上述许可证，尤其是 GPL-2.0 对应的源代码提供义务。
