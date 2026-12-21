# e11_ubuntu

[![build](https://github.com/zaoanshijie/e11_ubuntu/actions/workflows/build.yml/badge.svg)](https://github.com/zaoanshijie/e11_ubuntu/actions/workflows/build.yml)

**AIUniBOX E11（RK3566 / 2GB LPDDR4 / 32GB eMMC）主线 Linux 6.18 + Ubuntu 24.04 arm64 工程**

本仓库把「主线 6.18 内核 + Ubuntu Base 24.04 rootfs」方案落成可自动构建、可产物校验、可刷机回退的工程框架：
不改动设备上已验证可用的成品 U-Boot（`cx3566z_boot_0x40_to_32mb.bin`），只替换 **内核 Image + 设备树 DTB + Ubuntu rootfs**。

- 工作流：[`.github/workflows/build.yml`](.github/workflows/build.yml)（DTS 校验 → 内核/模块 → rootfs → 镜像组装）
- 文档入口：[`docs/00-索引.md`](docs/00-索引.md)；当前状态：[`docs/02-工程状态.md`](docs/02-工程状态.md)
- 实施细则：[`docs/03-实施细则.md`](docs/03-实施细则.md)；移植指南：[`docs/04-工程移植指南.md`](docs/04-工程移植指南.md)

> **验证边界**：本仓库目前是**构建框架 + 待实机验证方案**。主线 6.18 内核与 DTB 可在 GitHub Actions 上编译；Ubuntu rootfs 由官方 Ubuntu Base 24.04.5 arm64 生成；**尚未在 E11 实机上启动验证**，所有硬件驱动行为以实机为准。刷机前请先做全盘备份（见 [`docs/07-验证与回退.md`](docs/07-验证与回退.md)）。

---

## 1. 方案概要

```
成品 U-Boot（不改，0x40 起 32 MiB）
   └─ boot.scr (mkimage) 加载 boot 分区（ext4, 380 MiB）：
        Image（主线 6.18.70）+ initrd.img + dtb/rockchip/rk3566-e11.dtb
        booti → root=PARTUUID=… rw console=ttyS2,1500000 cma=256M fbcon=rotate:3
             └─ p2 rootfs（ext4）：Ubuntu Base 24.04.5 arm64 + 基础软件包
```

| 分区 | 起始 | 大小 | 内容 | 刷写地址（RKDevTool 扇区） |
|---|---|---:|---|---|
| GPT | LBA 0 | 17,408 B（主 GPT） | `e11-ubuntu-gpt.bin` | `0x00000000` |
| p1 `e11boot` | LBA 65,536（32 MiB） | 380 MiB | ext4：`Image`、`initrd.img`、`dtb/`、`boot.scr`、`fnEnv.txt` | 随合并镜像 `0x00010000` 起 |
| p2 `e11root` | LBA 876,544（428 MiB） | 3072 MiB（默认） | ext4：Ubuntu 24.04 rootfs + 内核模块 | 随合并镜像 |
| 引导区 | LBA 64（32 KiB） | 32 MiB | **保持原样，不改不刷** | — |

产物（GitHub Actions `e11-image` artifact）：

- `e11-ubuntu-gpt.bin` → `0x00000000`
- `e11-ubuntu-from32mb.img.zst` → `0x00010000`（解压后从 32 MiB 起覆盖 boot + rootfs）
- `e11-boot.ext4.zst`（单独回滚 boot 分区用）、`boot.scr`、`fnEnv.txt`、`sha256sums.txt`

## 2. 仓库结构

```
.github/workflows/build.yml   CI：dtb → kernel → rootfs → image
configs/e11.config            E11 内核配置片段（叠加 arm64 defconfig）
dts/rk3566-e11.dts            从上游 rk3566-cx3566-z.dts 派生的 E11 设备树
boot/boot.cmd.in, fnEnv.txt   U-Boot 启动脚本模板与环境变量
scripts/
  build-kernel.sh             取源码 → 打 DTS/配置 → 编 Image/DTB/modules → 打包
  build-rootfs.sh             Ubuntu Base 24.04.5 → chroot 装包 → rootfs tar.zst
  build-image.sh              注入模块/initramfs → boot.ext4 / rootfs.ext4 / GPT / 合并镜像
rootfs/setup-rootfs.sh        chroot 内安装与系统配置（账号、SSH、网络、串口控制台）
rootfs/overlay/               覆盖进 rootfs 的文件（fstab 等）
drivers/                      旧仓库实测驱动源码：panel / audio / camera / wifi 说明
docs/                         工程说明、状态、实施细则、移植指南、硬件基线、验证回退
THIRD-PARTY-NOTICES.md        上游来源与许可证说明
```

## 3. 快速开始

### 3.1 在 GitHub Actions 构建（推荐）

推送 `main` 或在 Actions 页面手动运行 **build** 工作流，完成后下载 artifacts：

| artifact | 内容 |
|---|---|
| `e11-dtb` | `rk3566-e11.dtb`、反编译校验文件、最终 `.config` |
| `e11-kernel` | `e11-kernel-6.18.70.tar.zst`（Image、DTB、System.map、config、modules） |
| `e11-rootfs` | `ubuntu-rootfs.tar.zst`、`rootfs-manifest.txt` |
| `e11-image` | GPT、boot 镜像、合并镜像、启动脚本、校验和 |

### 3.2 本地复现（Ubuntu 24.04 x86_64 + sudo）

```bash
sudo apt-get update
sudo apt-get install -y build-essential flex bison bc libssl-dev libelf-dev \
  libncurses-dev device-tree-compiler gcc-aarch64-linux-gnu kmod zstd \
  qemu-user-static binfmt-support gdisk e2fsprogs u-boot-tools curl

bash scripts/build-kernel.sh dtb      # 先快速校验 DTS
bash scripts/build-kernel.sh full     # 内核 + 模块
bash scripts/build-rootfs.sh          # Ubuntu rootfs
bash scripts/build-image.sh           # GPT / boot / rootfs / 合并镜像
```

产物统一在 `out/`。详见 [`docs/06-构建与产物.md`](docs/06-构建与产物.md)。

## 4. 当前状态（2026-12-21）

**M1 构建框架已全流程跑通**：[run 50741382428](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/50741382428)（commit `8ed75ce`）四个 job 全部成功；首次全绿为 [run 50739336883](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/50739336883)（commit `6ce7e46`，9 分 22 秒）。

| 项 | 状态 |
|---|---|
| 工程文档（说明 / 实施细则 / 移植 / 状态 / 基线 / 回退） | ✅ 完成 |
| GitHub Actions 工作流（dtb → kernel → rootfs → image） | ✅ 全绿（run 50741382428） |
| 主线 6.18.70 内核 + `rk3566-e11.dtb` 编译 | ✅ `Image` 51,771,904 B，1,444 个模块，DTB 136,219 B |
| Ubuntu 24.04.5 rootfs | ✅ 226 个包，`ubuntu-rootfs.tar.zst` 77 MB |
| 镜像组装（GPT / boot.ext4 / 合并镜像 / initramfs 31.9 MB） | ✅ `e11-ubuntu-from32mb.img.zst` 199 MB |
| 实机首次启动、网口 / 内屏 / 音频 / 按键 / WiFi / 摄像头 | ❌ 未实机验证（未连接、未写入设备） |
| out-of-tree 驱动（`e11_panel`、`e11_backlight`、`acm8623`、88x2es、camera）重编 | ❌ 未开始（源码已纳入 `drivers/`；面板驱动需适配主线 DSI bridge 模型） |

详细状态、产物校验和、CI 迭代记录与未验证项见 [`docs/02-工程状态.md`](docs/02-工程状态.md)。

## 5. 与既有仓库的关系

本仓库专注于「主线 6.18 + Ubuntu」一条路线，硬件事实、原厂 DTB 提取结果与驱动来源均来自既有 E11 fnOS 工程记录（`AIUniBOX-E11-fnos`）：

- 启动链与刷机地址：旧项目 `启动流程与刷机文件对照.md`
- 内屏时序与初始化序列：旧项目 `内屏点亮终局.md`（375 字节序列已固化在 `dts/rk3566-e11.dts`）
- 音频 / 按键 / WiFi 实测：旧项目 `音频WiFi摄像头调查报告-2026-12-05.md`、`CAMERA.md`
- 驱动源码：`drivers/panel`、`drivers/audio`、`drivers/camera` 来自旧仓库 `firmware/`

## 6. 安全与免责声明

- 刷机有变砖风险；**必须先全盘备份**，且不要用 RKDevTool 读取超过 32 MiB 的区域作为备份（见 [`docs/07-验证与回退.md`](docs/07-验证与回退.md)）。
- 公开镜像内置实验室默认账号 `e11`，初始口令 `e11`；**首次登录后必须立即修改**，不要直接暴露到公网。
- 仓库不包含任何真实设备备份、序列号、密钥、用户数据或现场网络地址。
- 内核、DTS 与部分驱动来自第三方，许可证见 [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md)。
