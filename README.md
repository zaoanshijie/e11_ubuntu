# e11_ubuntu

## E11 Ubuntu 24.04.5 · Linux 6.18.70 · RC8

**[下载完整 USB 验证版](https://github.com/zaoanshijie/e11_ubuntu/releases/tag/usb-v0.1.8-rc8)** · [重刷、回退和新机首测](docs/E11-RC8.md) · [当前状态](docs/STATUS.md) · [操作记录](docs/verification-20270101.md) · [发布检查](docs/release-audit.md)

先重刷旧机测试 U 盘。请保留可用引导和独立回退盘，勿将 USB 镜像写入 eMMC。内置 Wi-Fi，显示、音频、摄像头、云台和蓝牙实验文件位于 /opt/e11/lab。原厂蓝牙固件需本地准备。初次启动在隔离网络立即修改 e11 口令，串口核对新生成的 SSH 主机指纹。

以下按历史记录保留，涉及分区和安装的操作请以 RC8 手册为准。

## 2027-01-01 · 集成 RC7（源码与诊断工具预发布）

**[当前状态、测试边界、下一步](docs/STATUS.md)** · [集成发布说明](docs/release-notes/integration-v0.1.8-rc7.md) · [主分支 CI](https://github.com/zaoanshijie/e11_ubuntu/actions/workflows/build.yml)

已合入引导 RC6 和系统网络 RC1–RC6。默认 USB 优先、LAN 第一组；蓝牙私有构建与第二组 LAN 均需显式启用。不是整盘稳定版。不要按旧文档写入 GPT、完整引导区或初始化 p3。CI USB 产物仅供隔离测试，不是板级验收结果。

## 历史版本记录（以下操作不作为 RC7 安装说明）

> **U-Boot RC6 预发布：[配置恢复与测试](docs/uboot-rc6.md) · [普通合成与回读](docs/uboot-rc5.md) · [沿用的固件实测记录](docs/uboot-rc5-tests.md)**。本标签不发布通用整段引导镜像。只使用 Release 的分段 ZIP；下文历史版本整包、分区和安装说明不适用于本版本。

> **2026-12-30 集成预发布**：[总体流程、启动核验与逐驱动记录](docs/16-integration.md)。新机先读[屏幕测试清单](docs/port/panel.md)。不是已验收刷机包；勿用历史分区步骤覆盖原机。

[![build](https://github.com/zaoanshijie/e11_ubuntu/actions/workflows/build.yml/badge.svg)](https://github.com/zaoanshijie/e11_ubuntu/actions/workflows/build.yml)

**AIUniBOX E11（RK3566 / 2GB LPDDR4 / 32GB eMMC）主线 Linux 6.18 + Ubuntu 24.04 arm64 工程**

本仓库把「主线 6.18 内核 + Ubuntu Base 24.04 rootfs」方案落成可自动构建、可产物校验、可刷机回退的工程框架：
默认沿用设备上已验证可用的成品 U-Boot（`cx3566z_boot_0x40_to_32mb.bin`，不重编、不改写），只替换 **GPT 分区表 + 内核 Image + 设备树 DTB + Ubuntu rootfs**。
另提供**实验性的 U-Boot 源码重建**（`radxa/u-boot` 2017.09 + `rkbin` 固定提交，CI 产出 `e11-uboot` artifact，尚未实机验证），并已加入默认关闭的可配置 U-Boot 控制台日志 UDP 组播镜像（固定 `239.255.77.77:47777`）、E11 GMAC1 配置、U 盘优先启动（`usb0`→`mmc0`，补齐 E11 USB 供电）、按键启动模式（音量+ → Loader，音量- → Maskrom）与设备无关的 `boot.scr`，见 [`uboot/README.md`](uboot/README.md)、[`uboot/usbboot/README.md`](uboot/usbboot/README.md) 与 [`uboot/keymode/README.md`](uboot/keymode/README.md)。

**桌面与工具（v0.1.2 起）**：rootfs 内置 **LXQt 桌面**（SDDM 自动登录用户 `e11`，X11 下自动旋转 DSI 内屏为横屏）、**SSH 服务端/客户端**（Ubuntu 24.04 `ssh.socket` 套接字激活）、**mmc-utils / nano / vim**，以及网络、存储、串口、输入、音视频、压力/内存测试等排查工具（完整清单见 [`docs/03-实施细则.md`](docs/03-实施细则.md) 阶段 4 与 [`docs/release-notes/v0.1.2.md`](docs/release-notes/v0.1.2.md)）。另提供**自包含可启动 U 盘整盘镜像** `e11-ubuntu-usb.img.zst` 与 **Windows 图形烧录工具**（见 [`tools/windows/README.md`](tools/windows/README.md)）：清空 U 盘后把镜像写入 U 盘即可从 USB 启动完整 Ubuntu + LXQt，不依赖 eMMC。

- 工作流：[`.github/workflows/build.yml`](.github/workflows/build.yml)（DTS 校验 → 内核/模块 → rootfs → 镜像组装）
- 文档入口：[`docs/00-索引.md`](docs/00-索引.md)；当前状态：[`docs/02-工程状态.md`](docs/02-工程状态.md)
- 下任 LLM 交接入口（总任务/架构/进度/待办/操作要点）：[`docs/14-交接总览.md`](docs/14-交接总览.md)
- 工具使用手册（串口桥 / SSH / U-Boot 控制台 / 刷机 / 构建 CI / 按键标定 / 旧工程工具）：[`docs/16-工具使用手册.md`](docs/16-工具使用手册.md)
- 旧工程归档（原 fnOS / E11 Studio 全量文档与工具源码，已停止维护）：[`docs/15-fnOS-legacy/README.md`](docs/15-fnOS-legacy/README.md)
- **完整刷机流程**：[`docs/08-分区与刷机流程.md`](docs/08-分区与刷机流程.md)
- 实施细则：[`docs/03-实施细则.md`](docs/03-实施细则.md)；移植指南：[`docs/04-工程移植指南.md`](docs/04-工程移植指南.md)
- U-Boot 源码重建（实验性）：[`uboot/README.md`](uboot/README.md)

> **原厂镜像对照修正（2026-12-22）**：依据原厂 `boot_a` DTB 修正了 DTS/U-Boot 中从 CX3566-Z 误带入的 USB/面板供电、GMAC 延时、PMIC 地址、UART 与 GPIO3 hog 等配置，详见 [`docs/09-原厂镜像对照与修正.md`](docs/09-原厂镜像对照与修正.md)。

> **验证边界**：主线 6.18 内核、DTB、Ubuntu rootfs 与刷机镜像在 GitHub Actions 上构建。**实机首启日志（v0.1.0）确认 U-Boot 能读取 boot 分区并加载 `Image`/`dtb`，但 `booti` 拒绝裸 `initrd.img`（`Wrong Ramdisk Image Format`）**；已改为 `uInitrd` 并在 [v0.1.1](https://github.com/zaoanshijie/e11_ubuntu/releases/tag/v0.1.1) 修复。**v0.1.2 新增 LXQt 桌面/诊断工具与 U 盘整盘镜像/Windows 烧录工具；v0.1.3 修复 U-Boot `boot.scr` 解析、PXE 回退循环与串口 console 覆盖；v0.1.6 在 v0.1.5（GPU panfrost、千兆网口 DHCP、GPT 备份修复、U-Boot 告警修正、常见文件系统 exFAT/NTFS/FAT/Btrfs/XFS/F2FS/ISO9660/UDF 均已实机验证）基础上启用 chrony 网络校时，修复无 RTC 导致重启后时间回退到构建日期（见 [`docs/release-notes/v0.1.6.md`](docs/release-notes/v0.1.6.md)）；下一版 v0.1.8 接入 RK3566 NPU：rknpu 0.9.8 树外模块 + librknnrt 2.5.0 + rknn_bench（见 [`docs/13-NPU移植实施.md`](docs/13-NPU移植实施.md)），待构建与实机验证；v0.1.7 按实机 ADC 值修正按键进 Loader/Maskrom 阈值（见 [`docs/release-notes/v0.1.7.md`](docs/release-notes/v0.1.7.md)）；v0.1.5 说明见 [`docs/release-notes/v0.1.5.md`](docs/release-notes/v0.1.5.md)；实时结果以 Release 与 `docs/02-工程状态.md` 为准**。刷机前必须先做全盘备份（见 [`docs/08-分区与刷机流程.md`](docs/08-分区与刷机流程.md) §3 与 [`docs/07-验证与回退.md`](docs/07-验证与回退.md)）。

---

## 1. 方案概要

```
成品 U-Boot（不改，0x40 起 32 MiB）
   └─ boot.scr (mkimage) 加载 boot 分区（ext4, 380 MiB）：
        Image（主线 6.18.70）+ uInitrd（mkimage 封装的 initramfs）+ dtb/rockchip/rk3566-e11.dtb
        booti → root=PARTUUID=0e110002-0000-4000-8000-e11b00700002 rw console=ttyS2,1500000 cma=256M fbcon=rotate:3
             └─ p2 rootfs（ext4）：Ubuntu Base 24.04.5 arm64 + 基础软件包
                  └─ 首启 e11-data-init：修复备份 GPT + 格式化 p3 → 挂载 /data（ext4）
```

### 1.1 分区布局（与飞牛 fnOS 同一套 GPT 骨架）

GPT 与 fnOS 使用相同的整盘扇区几何（总 61,194,240 扇区 = 29.18 GiB），差别只在内容与固定 UUID：

| 分区 | 起始 LBA | eMMC 偏移 | 大小 | 文件系统 / 内容 | 刷写地址（RKDevTool 扇区） |
|---|---:|---:|---:|---|---|
| 主 GPT | 0 | 0 | 17,408 B（34 扇区） | `e11-ubuntu-gpt.bin` | `0x00000000` |
| 引导区 | 64 | 32 KiB | 32 MiB | 成品 U-Boot/idbloader，**不重编不改写** | `0x00000040`（通常不写） |
| p1 `e11boot` | 65,536 | 32 MiB | 380 MiB | ext4：`Image`、`uInitrd`、`dtb/`、`boot.scr`、`fnEnv.txt` | 随合并镜像写 `0x00010000` |
| p2 `e11root` | 876,544 | 428 MiB | 10,304 MiB（10.06 GiB） | ext4：Ubuntu 24.04 rootfs + 内核模块 | 合并镜像内偏移 396 MiB |
| p3 `e11data` | 21,981,184 | 10,733 MiB | 19,146 MiB（18.70 GiB） | ext4：首启格式化并挂载 `/data` | 不在镜像内，首启自动创建 |
| 备份 GPT | 61,194,207 | 盘尾 16,896 B | 33 扇区 | 首启校验后用 `gdisk` 恢复菜单（`r`→`d`）从主 GPT 重建（`sgdisk -e` 无效） | — |

固定标识：Disk GUID `0e110000-0000-4000-8000-e11b00700000`；p1/p2/p3 PARTUUID `…700001`/`…700002`/`…700003`。详细对照、扇区计算与 `ROOT_MIB`/`TOTAL_SECTORS` 参数见 [`docs/08-分区与刷机流程.md`](docs/08-分区与刷机流程.md) §1。

### 1.2 刷机产物（GitHub Actions `e11-image` artifact）

- `e11-ubuntu-gpt.bin` → 写 `0x00000000`
- `e11-ubuntu-from32mb.img.zst` → 解压后写 `0x00010000`（10,700 MiB：boot + rootfs）
- `e11-boot.ext4.zst`（单独回滚/更新 boot 分区用）、`boot.scr`、`fnEnv.txt`、`initrd.img-6.18.70`（原始 zstd cpio）、`uInitrd-6.18.70`（boot 分区实际使用的 legacy uImage）、`image-manifest.txt`、`sha256sums.txt`
- `bootloader/cx3566z_boot_0x40_to_32mb.bin` → 仅原厂安卓机首次转换写 `0x00000040`（仓库与 Release 均提供）


### 1.3 发布版本下载（GitHub Release）

上一版预发布（修复 v0.1.0 的 initrd 引导失败）：<https://github.com/zaoanshijie/e11_ubuntu/releases/tag/v0.1.1>（最新为 §1.4 的 v0.1.2）

- 构建来源：tag `v0.1.1`（commit `68fe2465`）→ [run 50837031601](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/50837031601)，五 job（含 `release`）全绿，19 个资产；**v0.1.0 请勿用于启动**：实机日志显示原版 U-Boot 2017.09 的 `booti` 拒绝裸 `initrd.img`（`Wrong Ramdisk Image Format`），v0.1.1 改为加载 mkimage 封装的 `uInitrd`（31,951,333 B）。
- **直接刷机**用：`e11-ubuntu-gpt.bin`、`e11-ubuntu-from32mb.img.zst`（解压为 `.img`）；只修复/更新 boot 分区用 `e11-boot.ext4.zst`（解压后写 `0x00010000`，380 MiB）。
- 原厂安卓机首次转换：再加 `cx3566z_boot_0x40_to_32mb.bin`（写 `0x00000040`）。
- 其余资产：`e11-kernel-6.18.70.tar.zst`、`ubuntu-rootfs.tar.zst`、`rk3566-e11.dtb`、`initrd.img-6.18.70`、`uInitrd-6.18.70`、`boot.cmd`、`boot.scr`、`fnEnv.txt`、`boot`/`rootfs`/镜像 manifest、`e11-ubuntu-v0.1.1-sha256sums.txt`（全部资产校验和）。
- 下载命令：`gh release download v0.1.1 -R zaoanshijie/e11_ubuntu -D e11-v0.1.1`（或在浏览器 Release 页手动下载）。
- 校验：`cd e11-v0.1.1 && sha256sum -c e11-ubuntu-v0.1.1-sha256sums.txt`（Windows 用 `certutil -hashfile <文件> SHA256` 对照）。
- 刷入步骤见下文 §3.3 与 [`docs/08-分区与刷机流程.md`](docs/08-分区与刷机流程.md) §0（最短路径）/ §3–§9（完整流程）。**刷机前必须全盘备份；首启会格式化 p3 数据分区。**

> 原厂安卓机首次转换还需把 Release 内的 `cx3566z_boot_0x40_to_32mb.bin` 写到 `0x00000040`；已有 fnOS 引导的机器不写引导区。完整三行地址、Loader/Maskrom 进入方法、备份与首启检查见 [`docs/08-分区与刷机流程.md`](docs/08-分区与刷机流程.md)。

### 1.4 最新预发布 Release（v0.1.2：LXQt 桌面 + 排查工具 + Windows 烧录工具）

Release 页面：<https://github.com/zaoanshijie/e11_ubuntu/releases/tag/v0.1.2>（预发布，未实机验证）。主要新增：

- **桌面**：LXQt + SDDM 自动登录（用户 `e11` / 初始口令 `e11`）；X11 下 `/etc/xdg/autostart/e11-display-rotate.desktop` 自动把 DSI 内屏旋转为横屏（匹配 `fbcon=rotate:3`）；中文字体 `fonts-wqy-microhei`。
- **桌面之外的工具**：`mmc-utils`、`openssh-server` + `openssh-client`（`ssh.socket` 启用）、`nano`/`vim-tiny`、`htop`、`tmux`、`screen`、`strace`/`ltrace`/`lsof`、`tcpdump`/`iperf3`/`socat`/`netcat`/`dnsutils`/`mtr-tiny`、`gdisk`/`parted`/`dosfstools`/`exfatprogs`/`smartmontools`/`hdparm`/`nvme-cli`/`lsscsi`/`fio`、`i2c-tools`/`gpiod`/`evtest`/`libinput-tools`/`v4l-utils`/`alsa-utils`/`picocom`/`minicom`/`bluetooth`、`mpv`/`ffmpeg`、`python3`/`python3-serial`/`git`/`jq`/`zip`/`unzip`/`rsync`、`xinput`/`xrandr`/`wmctrl`/`xdotool` 等。
- **U 盘整盘镜像**：`e11-ubuntu-usb.img.zst`（解压 11,205,083,136 B = 10,686 MiB）——独立 GPT + p1 boot 380 MiB + p2 rootfs 10,304 MiB，默认 `root=PARTUUID=0e110012-0000-4000-8000-e11b00a00002`、`/etc/fstab` 根卷标 `e11rootusb`，不与 eMMC 冲突；插 U 盘优先从 USB 启动完整系统。
- **Windows 烧录工具**：`e11-usb-flasher-v0.1.2.zip`（内含 `flash-usb.cmd`、`e11-usb-flasher.ps1`、`README.md`、`zstd.exe` v1.5.6 win64 与许可证）——仅列出 USB 磁盘、清空所选 U 盘后流式解压写入镜像、支持 `.sha256` 校验与可选回读校验，写完将 U 盘设为脱机。详见 [`tools/windows/README.md`](tools/windows/README.md)。
- 既有 eMMC 刷机资产与三区布局不变：仍按 §1.2 / §3.3 刷 `e11-ubuntu-gpt.bin`（`0x00000000`）与新的 `e11-ubuntu-from32mb.img.zst`（`0x00010000`）；原厂安卓机首次转换再加 `cx3566z_boot_0x40_to_32mb.bin`（`0x00000040`）。

**v0.1.2 发布记录**：tag `v0.1.2`（commit `a7ec26eb`）→ [run 51017297593](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/51017297593) 六 job（dtb / kernel / rootfs / image / uboot / release）全绿（约 28 分 34 秒），Release 共 **25 个资产**；`e11-ubuntu-usb.img.zst` 502,136,279 B（sha256 `dc9b4800…e086db4`）、`e11-usb-flasher-v0.1.2.zip` 669,552 B（`87e5d775…cf30643`）、`ubuntu-rootfs.tar.zst` 378,897,995 B（856 包，`71d1e3bf…96594b0a`）、`e11-ubuntu-from32mb.img.zst` 502,182,406 B（`141db183…8821d46b`）、`e11-boot.ext4.zst` 49,317,626 B（`43b8bd96…48c05cda`）、`e11-ubuntu-gpt.bin` 17,408 B（`57dfbb2a…500bfaf3`，确定性不变）。**校验和以 Release 资产 `e11-ubuntu-v0.1.2-sha256sums.txt` 为准；未实机刷写/启动验证。**

## 2. 仓库结构

```
.github/workflows/build.yml   CI：dtb → kernel → rootfs → image，并行 uboot 源码编译（tag v* 追加 release）
bootloader/                   成品引导区镜像（cx3566z_boot_0x40_to_32mb.bin，仅原厂安卓机首次转换用）
uboot/                        U-Boot 源码重建（build-uboot.sh / pack_uboot.py / README，实验性）
  netlog/                     控制台日志 UDP 组播镜像（239.255.77.77:47777）与 E11 gmac1 补丁
  usbboot/                    U 盘优先启动补丁（usb0→mmc1→mmc0）与 U 盘启动说明
configs/e11.config            E11 内核配置片段（叠加 arm64 defconfig）
dts/rk3566-e11.dts            从上游 rk3566-cx3566-z.dts 派生的 E11 设备树
boot/boot.cmd.in, fnEnv.txt   U-Boot 启动脚本模板与环境变量
scripts/
  build-kernel.sh             取源码 → 打 DTS/配置 → 编 Image/DTB/modules → 打包
  build-rootfs.sh             Ubuntu Base 24.04.5 → chroot 装包 → rootfs tar.zst
  build-image.sh              注入模块/initramfs/数据分区初始化 → boot.ext4 / rootfs.ext4 / 三区 GPT / 合并镜像
rootfs/setup-rootfs.sh        chroot 内安装与系统配置（LXQt/SDDM 自动登录、SSH socket、账号/组、网络、串口控制台、e11-data-init 使能、诊断工具集）
rootfs/overlay/               覆盖进 rootfs 的文件（fstab、e11-data-init 脚本与服务、LXQt 显示旋转自启动）
tools/windows/                Windows U 盘烧录工具：图形界面脚本 e11-usb-flasher.ps1、flash-usb.cmd、README（Release 打包时附带 zstd.exe）
tools/console/                串口桥客户端与按键采样工具：serial_bridge_console.py、e11_serial.py、keyraw.py
drivers/                      驱动源码：npu/（rknpu 0.9.8 树外模块 + librknnrt 2.5.0/rknn_bench，已接入构建）/ panel / audio / camera / wifi
docs/                         工程说明、状态、实施细则、移植指南、硬件基线、构建产物、验证回退、分区与刷机流程、NPU 移植实施（13）、交接总览（14）、旧工程归档（15-fnOS-legacy/）、工具使用手册（16）
THIRD-PARTY-NOTICES.md        上游来源与许可证说明
```

## 3. 快速开始

### 3.1 在 GitHub Actions 构建（推荐）

推送 `main` 或在 Actions 页面手动运行 **build** 工作流，完成后下载 artifacts：

| artifact | 内容 |
|---|---|
| `e11-dtb` | `rk3566-e11.dtb`、反编译校验文件、最终 `.config` |
| `e11-kernel` | `e11-kernel-6.18.70.tar.zst`（Image、DTB、System.map、config、modules，含 `extra/rknpu.ko`）、`rknpu.ko` |
| `e11-rootfs` | `ubuntu-rootfs.tar.zst`（含 `librknnrt.so`/`rknn_bench`）、`rootfs-manifest.txt` |
| `e11-image` | GPT、boot 镜像、合并镜像、启动脚本、manifest、校验和（**刷机用**） |
| `e11-uboot` | 源码构建的引导区（实验性，**未实机验证**）：`idbloader.img`、`u-boot.itb`、`e11-uboot-0x40_to_32mb.bin`、manifest |

### 3.2 本地复现（Ubuntu 24.04 x86_64 + sudo）

```bash
sudo apt-get update
sudo apt-get install -y build-essential flex bison bc libssl-dev libelf-dev \
  libncurses-dev device-tree-compiler gcc-aarch64-linux-gnu kmod zstd \
  qemu-user-static binfmt-support gdisk e2fsprogs u-boot-tools curl

bash scripts/build-kernel.sh dtb      # 先快速校验 DTS
bash scripts/build-kernel.sh full     # 内核 + 模块
bash scripts/build-rootfs.sh          # Ubuntu rootfs
bash scripts/build-image.sh           # 三区 GPT / boot / rootfs / 合并镜像
```

产物统一在 `out/`。详见 [`docs/06-构建与产物.md`](docs/06-构建与产物.md)。

### 3.3 刷机流程（速览，完整版见 `docs/08-分区与刷机流程.md`）

1. **备份**：在现有系统内 `dd if=/dev/mmcblk0 | gzip > 外接盘/e11-emmc-full.img.gz`，校验 `gzip -t` 与 SHA256（不要用 RKDevTool 读超过 32 MiB）。
2. **校验产物**：`sha256sum -c sha256sums.txt`；解压 `e11-ubuntu-from32mb.img.zst`（Windows 用 7-Zip 24.09+ 或 `zstd -d`）。
3. **进 Loader**：断电 → 按住「电源 + 音量+」→ 插 Type-C 到电脑 → 插 12V → 5 秒后松手，RKDevTool 显示「发现一个 LOADER 设备」。
4. **写入**（每行勾「强制按地址写」，`Loader` 行不勾）：

   | 存储 | 地址 | 文件 |
   |---|---|---|
   | EMMC | `0x00000000` | `e11-ubuntu-gpt.bin` |
   | EMMC | `0x00000040` | `cx3566z_boot_0x40_to_32mb.bin`（**仅原厂安卓机**；已有 fnOS 引导时跳过） |
   | EMMC | `0x00010000` | `e11-ubuntu-from32mb.img`（解压后 10,700 MiB） |

5. **首启**：拔 Type-C，接 HDMI/网线/12V；串口 `ttyS2 1500000 8N1`；等待启动后 `e11` / `e11` 登录并立即 `passwd` 改密；核对 `uname -r`、`lsblk`、`df -h / /data`、`ip -br addr`。

### 3.4 U 盘启动（完整 U 盘系统镜像，v0.1.2）

不写 eMMC 也能测试：下载 Release 的 `e11-ubuntu-usb.img.zst` + `e11-usb-flasher-v0.1.2.zip` → Windows 解压工具包并运行 `flash-usb.cmd`（管理员）→ 选择镜像与目标 U 盘（≥ 16 GB 推荐；解压后 10,686 MiB）→ 勾选确认并写入；或 Linux 下 `zstd -d -f e11-ubuntu-usb.img.zst -o e11-ubuntu-usb.img && sudo dd if=e11-ubuntu-usb.img of=/dev/sdX bs=4M status=progress conv=fsync`。插 E11 蓝色 USB-A 口上电，U-Boot 默认先试 `usb0`，随后串口出现 `starting USB...` → `Found U-Boot script /boot.scr`，进入 Ubuntu + LXQt（自动登录 `e11`，SSH 可用）。细节与限制见 [`tools/windows/README.md`](tools/windows/README.md) 与 [`docs/08-分区与刷机流程.md`](docs/08-分区与刷机流程.md) §6.4/§6.5。

## 4. 当前状态（2026-12-22）

**实机首启日志（v0.1.0）已到达 U-Boot 并成功从 p1 读取 `boot.scr`/`fnEnv.txt`/`Image`/`dtb`（大小与 Release 一致），失败点为 `booti` 拒绝裸 `initrd.img`（`Wrong Ramdisk Image Format`）。修复版 [v0.1.1](https://github.com/zaoanshijie/e11_ubuntu/releases/tag/v0.1.1) 将 initrd 封装为 `uInitrd` 并重新构建发布（[run 50837031601](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/50837031601) 五 job 全绿，19 资产），待实机复测内核启动。**
**U-Boot 源码重建已在 CI 跑通（[run 50960808460](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/50960808460)，commit `69150ab`，job `U-Boot 源码编译`）：`radxa/u-boot` 2017.09 + `rkbin`（DDR v1.21 / BL31 v1.44）产出 `e11-uboot-0x40_to_32mb.bin`（33,521,664 B，sha256 `db4d99ef…f1a394`）；并加入 U-Boot proper 控制台日志的 UDP 组播镜像（`239.255.77.77:47777`，SPL/DDR/BL31 不覆盖）与 E11 gmac1 DTS（m0 引脚组、GPIO4_C2 复位、tx/rx delay），静态校验通过（FIT 内 DTB 149 节点、`eth0` 状态 okay、5 个 pinctrl phandle 全部有效）；仅完成构建与结构校验，未实机刷写。**
**本地构建验证（2026-12-22）：在 4 vCPU / 7.5 GiB x86_64 Ubuntu 24.04.5 主机按 `docs/06-构建与产物.md` §2 完整跑通 `build-kernel.sh full`（约 64 分钟，1,444 模块）、`build-rootfs.sh`（228 包，chroot 约 41 分钟）、`build-image.sh`（1 分 03 秒）与 `uboot/build-uboot.sh`（1 分 25 秒，修复了 `nm|grep -q` 在 pipefail 下的 SIGPIPE 误报），`out/sha256sums.txt` 9 项校验全部通过；GPT 与 CI 逐字节一致（`57dfbb2a…`）。仅本地构建与校验，未刷写设备；详见 `docs/06-构建与产物.md` §2.3。**
**U 盘优先启动（usbboot，实验性，未实机验证）：成品 U-Boot 默认已是 `boot_targets=usb0 mmc1 nvme0 nvme1 mmc0 …`（实机日志先 `starting USB...`），但旧 `boot.scr` 写死 `load mmc 0:1`，E25 配置也不驱动 E11 USB 供电。现已把 `boot/boot.cmd.in` 改为按 `devtype/devnum/distro_bootpart` 加载（支持 U 盘，`fnEnv.txt` 可加 `rootpart=` 覆盖根设备），并新增 `uboot/usbboot/usbboot.patch`：自建 U-Boot 顺序改为 `usb0 mmc1 mmc0 …`，E25 DTS 增加 6 个 E11 USB 供电 fixed regulator（GPIO0_A6、GPIO3_C7、GPIO3_D2..D5，boot-on）并禁用 E25 `led-sys`。CI 复验 [run `51001986838`](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/51001986838)（commit `ac91845`，dtb/uboot/kernel/rootfs/image 全绿）产出 `e11-uboot`：`u-boot.itb` 1,684,480 B（sha `2b86bf4d…9d776dc`）、blob 33,521,664 B（sha `97dfb1aa…f6417a3f`）。本地重建 `uboot/build-uboot.sh` 1 分 19 秒（`u-boot.itb` 1,684,480 B、DTB 159 节点、供电/GPIO/pinctrl phandle 校验通过）、`build-image.sh` 1 分 01 秒（`boot.scr` 2,349 B、GPT 不变 `57dfbb2a…`、9 项校验 OK）。U 盘制作/限制见 `uboot/usbboot/README.md`。**

| 项 | 状态 |
|---|---|
| 工程文档（说明 / 实施细则 / 移植 / 状态 / 基线 / 构建 / 验证回退 / 分区与刷机流程） | ✅ 完成 |
| GitHub Actions 工作流（dtb → kernel → rootfs → image；并行 uboot） | ✅ 全绿（run 50780302969；uboot job 见 run 50960808460） |
| U-Boot 源码重建（vendor 2017.09，实验性，含 netlog 组播日志 / E11 gmac1 / usbboot） | 🟡 原厂对照修正版本地重编/静态校验通过；❌ 未实机刷写 | 修正版 `u-boot.itb` 1,683,968 B、blob sha `5b45cea2…2271a6`（`e11-vcc5v0-host`=GPIO4_C4、GMAC 0x28/0x21、SYR827@0x40）；历史 run `51001986838` 的 `97dfb1aa…` 含错误引脚已废弃；详见 `uboot/README.md` / `docs/09` |
| U 盘优先启动（成品 `usb0` 优先；自建 U-Boot 补 `usb0 mmc1 mmc0` + E11 USB-A 供电 GPIO4_C4，`boot.scr` 设备无关） | 🟡 本地构建/静态校验通过（2026-12-22 修正）；❌ 未实机验证 | FIT DTB `/e11-vcc5v0-host`→GPIO4 pin20、pinctrl bank4 pin20、`led-sys` disabled；旧 6 供电节点版已废弃；见 `uboot/usbboot/README.md` |
| LXQt 桌面 + 排查工具集（SSH/串口/网络/存储/音视频/输入/mmc-utils/nano 等） | ✅ CI 构建通过；❌ 未实机验证 | SDDM 自动登录 `e11`（session `lxqt`）、`ssh.socket` 启用、DSI 自动旋转自启动；包清单见 `rootfs/setup-rootfs.sh` 与 Release `rootfs-manifest.txt` |
| U 盘整盘镜像 `e11-ubuntu-usb.img.zst` + Windows 烧录工具 | ✅ CI 构建/静态校验通过；❌ 未实机启动 | 解压 11,205,083,136 B；独立 GPT/PARTUUID，`root=PARTUUID=0e110012-…`，根卷标 `e11rootusb`；工具见 `tools/windows/README.md` |
| Release v0.1.2（预发布） | ✅ 已发布，25 个资产；❌ 未实机复测 | [run 51017297593](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/51017297593) 六 job 全绿；`e11-ubuntu-usb.img.zst` 502,136,279 B（`dc9b4800…e086db4`）、`e11-usb-flasher-v0.1.2.zip` 669,552 B（`87e5d775…cf30643`）、rootfs 856 包（`71d1e3bf…96594b0a`） |
| Release v0.1.7（预发布，最新） | ✅ 已发布 30 个资产；已写入实机（sha `62b311b4…`），**音量+ 进 Loader、音量- 进 Maskrom 已实机复测通过** | 见 [`docs/release-notes/v0.1.7.md`](docs/release-notes/v0.1.7.md) |
| NPU（RKNPU 0.9.8 + RKNN 2.5.0，v0.1.8 起） | 🟡 已入仓库并接入内核/rootfs/CI 构建；构建机编译通过；❌ 未实机验证（SCMI/IOMMU/devfreq/推理） | `drivers/npu/`；说明与验收见 [`docs/13-NPU移植实施.md`](docs/13-NPU移植实施.md)（v0.1.8 待构建/发布，见 [`docs/release-notes/v0.1.8.md`](docs/release-notes/v0.1.8.md)） |
| Release v0.1.6（预发布） | ✅ 已发布 30 个资产；chrony 包与配置核对通过，实机 NTP 校时待验证 | 见 [`docs/release-notes/v0.1.6.md`](docs/release-notes/v0.1.6.md) |
| Release v0.1.5（预发布） | ✅ 已发布 30 个资产；GPU/网口/GPT/U-Boot 告警/常见文件系统均已实机验证通过 | 见 [`docs/release-notes/v0.1.5.md`](docs/release-notes/v0.1.5.md) |
| Release v0.1.4（预发布） | ✅ 已发布，30 个资产；已有实机日志确认启动到登录 | [run 51261124463](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/51261124463) 六 job 全绿；keymode 自建 U-Boot `e11-uboot-0x40_to_32mb.bin` 33,521,664 B（`4aabccc3…b169`）、`e11-boot.ext4.zst` 49,316,748 B（`77e0456a…`）、`e11-ubuntu-from32mb.img.zst` 502,182,576 B（`6c214a39…`）、`rk3566-e11.dtb` 133,623 B（`ff9dc582…`）；详见 [`docs/release-notes/v0.1.4.md`](docs/release-notes/v0.1.4.md) |
| 三区 GPT（p1 boot 380 MiB / p2 root 10,304 MiB / p3 data 19,146 MiB）与 `e11-data-init` 首启初始化 | ✅ 镜像/rootfs 构建验证；`/data` 初始化未实机运行 |
| 构建产物 | ✅ `Image` 51,771,904 B / 1,444 模块；DTB 136,219 B；rootfs 228 包；`e11-ubuntu-gpt.bin` 17,408 B；合并镜像 10,700 MiB（zst 199 MB） |
| 实机首次上电（U-Boot 读取 boot.scr / Image / DTB） | ✅ 已到达 U-Boot（v0.1.0 日志） |
| 内核启动（`booti` + uInitrd）与首启 `/data` 初始化 | 🟡 v0.1.1 已修复并构建；待实机复测 |
| 网口 / 内屏 / 音频 / 按键 / WiFi / 摄像头 | ❌ 未实机验证 |
| out-of-tree 驱动（`e11_panel`、`e11_backlight`、`acm8623`、88x2es、camera）重编 | ❌ 未开始（源码已纳入 `drivers/`；面板驱动需适配主线 DSI bridge 模型） |
| RKNPU 树外模块 + RKNN 运行时（`drivers/npu/`） | ✅ 构建机编译/DTB 校验通过；❌ 未实机验证 | DTS（MMU v1/OPP 去 `opp-supported-hw`/900-1000MHz 禁用）、`DMABUF_HEAPS*`、`build-kernel.sh` 树外模块校验、rootfs 安装 `librknnrt.so`/`rknn_bench`，详见 [`docs/13-NPU移植实施.md`](docs/13-NPU移植实施.md) |

详细状态、产物校验和、CI 迭代记录与未验证项见 [`docs/02-工程状态.md`](docs/02-工程状态.md)。

## 5. 与既有仓库的关系

本仓库专注于「主线 6.18 + Ubuntu」一条路线，硬件事实、原厂 DTB 提取结果与驱动来源均来自既有 E11 fnOS 工程记录（旧仓库 `yuanyiHY/AIUniBOX-E11-fnos`）：

- 启动链、刷机地址与 fnOS GPT 分区几何：旧项目 `启动流程与刷机文件对照.md`、`重装操作指南.md`、`存储空间与eMMC分区.md`
- 内屏时序与初始化序列：旧项目 `内屏点亮终局.md`（375 字节序列已固化在 `dts/rk3566-e11.dts`）
- 音频 / 按键 / WiFi 实测：旧项目 `音频WiFi摄像头调查报告-2026-12-05.md`、`CAMERA.md`
- 驱动源码：`drivers/panel`、`drivers/audio`、`drivers/camera` 来自旧仓库 `firmware/`

## 6. 安全与免责声明

- 刷机有变砖风险；**必须先全盘备份**，且不要用 RKDevTool 读取超过 32 MiB 的区域作为备份（见 [`docs/08-分区与刷机流程.md`](docs/08-分区与刷机流程.md) §3、§10）。
- 首次启动会格式化 p3 数据分区（从 fnOS 迁移时 `p3` 的原数据会被清空）；刷机前务必备份并单独导出用户数据。
- 公开镜像内置实验室默认账号 `e11`，初始口令 `e11`；**首次登录后必须立即修改**，不要直接暴露到公网。
- 仓库不包含任何真实设备备份、fnOS 镜像、序列号、密钥、用户数据或现场网络地址。
- 内核、DTS 与部分驱动来自第三方，许可证见 [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md)。
