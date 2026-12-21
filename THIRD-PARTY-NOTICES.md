# 第三方来源与许可证说明

本仓库只保存配置、脚本、设备树与自写驱动源码，不镜像上游大文件；构建时由脚本按固定版本拉取。

| 组件 | 来源 | 版本 / 引用 | 许可证 | 说明 |
|---|---|---|---|---|
| 主线 6.18 内核源码 | `https://github.com/ophub/linux-6.18.y` | commit `0c57f6dbefdd68d9fcef7ef2818e335d24b2fd99`（Makefile 6.18.70） | GPL-2.0 | 构建时下载 tarball，不提交进仓库 |
| CX3566-Z 设备树基线 | 上述内核 `arch/arm64/boot/dts/rockchip/rk3566-cx3566-z.dts` | 同上 | (GPL-2.0+ OR MIT) | `dts/rk3566-e11.dts` 在其基础上按 E11 硬件修改，保留原版权头 |
| Ubuntu Base rootfs | `https://cdimage.ubuntu.com/ubuntu-base/releases/24.04/release/` | `ubuntu-base-24.04.5-base-arm64.tar.gz`，SHA256 `a91d5a93010193712d346d761372b7c9db6dfcf093893161c64ca107f05914f2` | 各软件包各自许可证（Ubuntu main/universe） | 构建时下载；生成的 rootfs 包含 Ubuntu 软件包 |
| 面板 / 背光驱动 | 旧 E11 项目 `firmware/panel-drv/` | `e11_panel.c`、`e11_backlight.c` | GPL-2.0 | 作者自写，SPDX 头保留 |
| ACM8623 音频驱动 | 旧 E11 项目 `firmware/audio-drv/` | `acm8623.c` | GPL-2.0 | 作者按 ACM8625P 手册第 13 章手写 |
| 摄像头驱动与 DTS 片段 | 旧 E11 项目 `firmware/camera57/` | `e11gc.c`、`rkcif-*`、`dw-mipi-csi2rx.c`、`camclock.c`、`vipower.c`、`*.dtsi` | GPL-2.0（`rkcif`/`dw-mipi-csi2rx` 源自 Linux 主线） | 仅作移植参考，未在主线 6.18.70 重编验证 |
| RTL8822ES WiFi 驱动 | `https://github.com/Cohen0415/rtl8822cs-driver` | 文档记录分支 `RTL8822ES_RTL8822CS-VE_WiFi_linux_v6.1-20260513` | Realtek 官方许可（随源码） | **不随本仓库分发**；需按 `drivers/wifi/README.md` 自行获取并打 6.18 补丁 |
| Ubuntu / systemd / 其他软件包 | Ubuntu 24.04 仓库 | — | 各自许可证 | 仅通过 apt 安装到 rootfs 镜像 |

> 若需再分发本仓库构建产物（内核、rootfs、镜像），请一并遵守上述许可证，尤其是 GPL-2.0 对应的源代码提供义务。
