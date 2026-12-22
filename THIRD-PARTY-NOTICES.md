# 第三方来源与许可证说明

本仓库只保存配置、脚本、设备树与自写驱动源码，内核、rootfs 等构建大文件在构建时按固定版本拉取；另原样附带一份成品引导区镜像（见下表），便于原厂安卓机首次转换时从 Release 一次性取齐文件。

| 组件 | 来源 | 版本 / 引用 | 许可证 | 说明 |
|---|---|---|---|---|
| 主线 6.18 内核源码 | `https://github.com/ophub/linux-6.18.y` | commit `0c57f6dbefdd68d9fcef7ef2818e335d24b2fd99`（Makefile 6.18.70） | GPL-2.0 | 构建时下载 tarball，不提交进仓库 |
| CX3566-Z 设备树基线 | 上述内核 `arch/arm64/boot/dts/rockchip/rk3566-cx3566-z.dts` | 同上 | (GPL-2.0+ OR MIT) | `dts/rk3566-e11.dts` 在其基础上按 E11 硬件修改，保留原版权头 |
| Ubuntu Base rootfs | `https://cdimage.ubuntu.com/ubuntu-base/releases/24.04/release/` | `ubuntu-base-24.04.5-base-arm64.tar.gz`，SHA256 `a91d5a93010193712d346d761372b7c9db6dfcf093893161c64ca107f05914f2` | 各软件包各自许可证（Ubuntu main/universe） | 构建时下载；生成的 rootfs 包含 Ubuntu 软件包 |
| 面板 / 背光驱动 | 旧 E11 项目 `firmware/panel-drv/` | `e11_panel.c`、`e11_backlight.c` | GPL-2.0 | 作者自写，SPDX 头保留 |
| ACM8623 音频驱动 | 旧 E11 项目 `firmware/audio-drv/` | `acm8623.c` | GPL-2.0 | 作者按 ACM8625P 手册第 13 章手写 |
| 摄像头驱动与 DTS 片段 | 旧 E11 项目 `firmware/camera57/` | `e11gc.c`、`rkcif-*`、`dw-mipi-csi2rx.c`、`camclock.c`、`vipower.c`、`*.dtsi` | GPL-2.0（`rkcif`/`dw-mipi-csi2rx` 源自 Linux 主线） | 仅作移植参考，未在主线 6.18.70 重编验证 |
| RTL8822ES WiFi 驱动 | `https://github.com/Cohen0415/rtl8822cs-driver` | 文档记录分支 `RTL8822ES_RTL8822CS-VE_WiFi_linux_v6.1-20260513` | Realtek 官方许可（随源码） | **不随本仓库分发**；需按 `drivers/wifi/README.md` 自行获取并打 6.18 补丁 |
| 成品引导区镜像 | 旧 E11 项目 `yuanyiHY/AIUniBOX-E11-fnos` 的 `images/cx3566z_boot_0x40_to_32mb.bin` | SHA256 `ae9e311a19c97bc8cfccbc5084186f3d395f72e03dc0769bc52a625215347d53`（32 MiB） | 原厂/上游（含 Rockchip Loader 与 U-Boot，U-Boot 为 GPL-2.0 等） | 与上游 `ophub/u-boot` `cx3566-z` 的 `idbloader` + `u-boot.itb` 一致；仅原厂安卓机首次转换写 `0x00000040`，本仓库不修改 |
| Ubuntu / systemd / 其他软件包 | Ubuntu 24.04 仓库 | — | 各自许可证 | 仅通过 apt 安装到 rootfs 镜像 |
| zstd Windows 工具（Release 附件） | `https://github.com/facebook/zstd/releases/tag/v1.5.6` | `zstd-v1.5.6-win64.zip`（SHA256 `7b4eff6719990e38aca93a4844c2e86a1935090625c4611f7e89675e999c56cc`） | BSD-3-Clause（见 `tools/windows/zstd-LICENSE.txt`） | Release job 下载后打入 `e11-usb-flasher-<tag>.zip`，仅随 Release 分发；不提交二进制到仓库 |

> 若需再分发本仓库构建产物（内核、rootfs、镜像），请一并遵守上述许可证，尤其是 GPL-2.0 对应的源代码提供义务。
