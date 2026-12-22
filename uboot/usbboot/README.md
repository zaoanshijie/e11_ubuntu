# U 盘优先启动（usbboot，实验性）

目标：**插入可启动 U 盘时从 U 盘启动，否则从 eMMC 启动**。

结论分两层：

- 引导顺序：**成品 U-Boot 已经是 U 盘优先**。从成品镜像 `bootloader/cx3566z_boot_0x40_to_32mb.bin` 提取的默认环境为
  `boot_targets=usb0 mmc1 nvme0 nvme1 mmc0 mtd2 mtd1 mtd0 pxe dhcp`（`distro_bootcmd` 依次执行 `bootcmd_usb0`、`mmc1`、`mmc0` …），
  实机 `ser.log` 也显示先 `starting USB...` 再 `Scanning mmc 0:1...`。
- 但“U 盘启动”此前有两个实际阻碍：
  1. 旧 `boot/boot.cmd.in` 全部写死 `load mmc 0:1 ...`。即使 U 盘的 `/boot.scr` 被加载，内核/initrd/DTB 仍从 eMMC p1 读，等于没有从 U 盘引导；
  2. E11 的 USB 供电/端口使能挂在 GPIO0_A6、GPIO3_C7、GPIO3_D2..D5，成品 U-Boot 使用 Radxa E25 配置，不会驱动这些引脚；U 盘可能没有 5V 而不能枚举。
  3. 自建 U-Boot 源码（`radxa/u-boot@cdbe95ed2fac`）默认 `boot_targets=nvme0 mmc1 mmc0 mtd2 mtd1 mtd0 usb0 pxe dhcp`，eMMC 反而在 USB 之前。

本次已修复上述代码与 DTS，并做本地构建/静态校验；**全部未在 E11 实机验证**。

## 1. 改动内容

### 1.1 `boot/boot.cmd.in`：与启动介质无关

- 优先使用 distro boot 导出的 `devtype` / `devnum` / `distro_bootpart`（从 eMMC 启动时为 `mmc 0:1`，从 U 盘启动时为 `usb 0:1`）；
  手工 `source` 等无这些变量时回退到 `mmc 0:1`。
- `fnEnv.txt`、`uInitrd`、`Image`、`dtb/rockchip/rk3566-e11.dtb` 均从同一启动介质读取。
- 默认 `root=PARTUUID=0e110002-…`（eMMC p2，与原来一致）；`fnEnv.txt` 新增可选 `rootpart=` 覆盖根设备（例如 `rootpart=/dev/sda2`）。

### 1.2 `uboot/usbboot/usbboot.patch`

应用在 `radxa/u-boot@cdbe95ed2fac` 上，由 `uboot/build-uboot.sh` 在 `netlog.patch` 之后自动 `patch -p1`：

| 文件 | 改动 |
|---|---|
| `include/configs/rockchip-common.h` | `BOOT_TARGET_DEVICES()` 顺序改为 **USB → MMC(1/0) → NVMe → MTD → RKNAND → PXE → DHCP** |
| `arch/arm/dts/rk3568-radxa-e25.dts` | 追加 E11 USB 供电 fixed regulator（`u-boot,dm-pre-reloc`、`regulator-boot-on`、`enable-active-high`），并把 `&gpio0`/`&gpio3` 及 2 个 pinctrl 节点标为 `u-boot,dm-pre-reloc`；禁用 E25 的 `led-sys`（E11 的 GPIO0_C1 是 codec pdn，不是系统 LED） |

供电节点（与内核 `dts/rk3566-e11.dts` 一致，`board_init()` 的 `regulators_enable_boot_on()` 会在 `usb start` 前拉高）：

| 节点 | GPIO | 用途 |
|---|---|---|
| `/e11-vcc5v0-host` | GPIO0_A6（pinctrl `<0 RK_PA6 RK_FUNC_GPIO>`） | 5V host 供电（同引脚也是面板 reset，高电平释放） |
| `/e11-vcc5v0-vbus` | GPIO3_C7（pinctrl `<3 RK_PC7 RK_FUNC_GPIO>`） | 5V VBUS 开关 |
| `/e11-usb-otg-vbus` | GPIO3_D2 | OTG VBUS |
| `/e11-usb-host-pwren` | GPIO3_D3 | USB host 电源使能 |
| `/e11-usb-hub-pwren` | GPIO3_D4 | USB hub 电源使能 |
| `/e11-usb-host3-pwren` | GPIO3_D5 | USB host3 电源使能 |

`boot_targets` 改动前后：

| | 默认 `boot_targets` |
|---|---|
| 成品 `cx3566z`（2024-06-01，`1ffc68640a1`） | `usb0 mmc1 nvme0 nvme1 mmc0 mtd2 mtd1 mtd0 pxe dhcp` |
| 自建（修改前，`cdbe95ed2fac`） | `nvme0 mmc1 mmc0 mtd2 mtd1 mtd0 usb0 pxe dhcp` |
| 自建（应用 `usbboot.patch` 后） | `usb0 mmc1 mmc0 nvme0 mtd2 mtd1 mtd0 pxe dhcp` |

### 1.3 构建与打包校验

- `uboot/build-uboot.sh`：应用 `usbboot.patch`；编完后在 `u-boot` 二进制中 `grep -aF 'boot_targets=usb0 mmc1 mmc0'`，防止补丁未生效。
- `uboot/pack_uboot.py`：校验 `u-boot.itb` 内包含 `boot_targets=usb0 mmc1 mmc0` 与 `e11_vcc5v0_host`（否则 DTB 被裁剪/补丁丢失时直接失败）。

## 2. 本地构建与静态校验（2026-12-22，4 vCPU x86_64 Ubuntu 24.04.5，未刷机）

| 产物 | 结果 |
|---|---|
| `idbloader.img` | 301,056 B，sha256 `5ce649e35379674f4a73db8493a7a18a21899ff40f96a29000086af34be37fbb` |
| `u-boot.itb` | **1,684,480 B**（原 1,682,944 B，+1,536 B），sha256 `bdb2fbb1b2287befc57f634384e668cc6a0d5c761734e94e4eb5d677882265b0` |
| `e11-uboot-0x40_to_32mb.bin` | 33,521,664 B，sha256 `cf93c0a22c8548516f6f0fa8c95a478565140179b089bb84025fc08e6941f6db` |
| 构建耗时 | `bash uboot/build-uboot.sh` 1 分 19 秒（经代理下载源码） |

FIT 内 U-Boot DTB 由 149 节点增至 **159 节点**，解析确认：

- `boot_targets=usb0 mmc1 mmc0 nvme0 mtd2 mtd1 mtd0 pxe dhcp`；
- 6 个供电节点 `compatible = "regulator-fixed"`、`regulator-boot-on`、`enable-active-high` 齐全，`gpio` phandle 分别指向 `/pinctrl/gpio@fdd60000`（pin 6 = GPIO0_A6）与 `/pinctrl/gpio@fe760000`（pin 23 = GPIO3_C7；pin 26–29 = GPIO3_D2..D5），flags 均为 0（高有效）；
- 两个 pinctrl 节点 `/pinctrl/e11-usb/e11-vcc5v0-{host,vbus}-en` 存在，`pinctrl-0` phandle 可解析，`/pinctrl/pcfg-pull-none` 存在；
- `/led-sys` 为 `status = "disabled"`（不再把 GPIO0_C1 当 E25 系统 LED 驱动）。

镜像侧（`bash scripts/build-image.sh`，1 分 01 秒，用同一内核/rootfs 重新生成 boot 分区与合并镜像）：

| 产物 | 结果 |
|---|---|
| `boot.cmd` / `boot.scr` | 2,277 B / **2,349 B**（原 1,530 B），sha256 `55b5f0bb…6f189f` / `823166ae…09a7` |
| `e11-boot.ext4.zst` | 48,860,336 B，sha256 `2db34eba…cbdf` |
| `e11-ubuntu-from32mb.img.zst` | 210,510,602 B，sha256 `c14b3022…ab51` |
| `e11-ubuntu-gpt.bin` | 17,408 B，sha256 `57dfbb2a…faf3`（与之前逐字节相同） |

`out/sha256sums.txt` 9 项 `sha256sum -c` 全部 OK；`bash -n` 语法检查与新 `mkimage` 编译通过。以上哈希仅对应本次本地构建（内核/rootfs 不改时 CI 会产出自己的哈希；GPT 因固定 GUID/布局保持确定性）。

## 3. 制作可启动 U 盘

前置：

- 使用**本次改动之后构建的 `boot.scr`**（CI 的 `e11-image` artifact 或重新执行 `build-image.sh` 后的 `out/`；v0.1.1 Release 里的旧 `boot.scr` 仍写死 `mmc 0:1`，放到 U 盘上仍会去读 eMMC 的 Image/DTB）；
- 成品 U-Boot 或应用 `usbboot.patch` 后的自建 U-Boot；建议插**蓝色 USB-A（USB 3.0）**口；
- U-Boot 2017.09 支持 ext2/3/4 与 FAT16/32，**不支持 exFAT/NTFS**。

步骤：

1. 给 U 盘建**一个分区**（多分区时把启动分区标为 bootable / `legacy_boot`，否则 `scan_dev_for_boot_part` 默认只扫 1 号分区），格式化为 ext4 或 FAT32。
2. 把 boot 分区文件复制到该分区根目录，保持目录结构：
   - `boot.scr`、`boot.cmd`（新版）
   - `Image`、`uInitrd`
   - `dtb/rockchip/rk3566-e11.dtb`
   - `fnEnv.txt`（可选；缺省也不影响加载）
3. （可选）根文件系统来源：
   - **默认**：内核、initrd、DTB 来自 U 盘，`root=` 仍是 eMMC p2（`PARTUUID=0e110002-…`），相当于 U 盘引导的“救援/试内核”模式，不依赖 U 盘容量；
   - **完整 U 盘根系统**：再准备第二个 ext4 分区放入 rootfs，并在 U 盘 `fnEnv.txt` 增加 `rootpart=/dev/sda2`（单 U 盘时内核通常命名为 `/dev/sda`；多盘时先确认）或该分区独立的 `PARTUUID=...`。
     ⚠️ 当前 rootfs 的 `/etc/fstab` 以 `LABEL=e11root` 挂 `/`；若 U 盘 p2 是从 eMMC p2 原样克隆，二者 `PARTUUID` 与卷标都相同，会冲突。需同时改 U 盘 p2 的卷标、`PARTUUID` 以及其 `/etc/fstab`，该路径**未验证**，不要把它当作克隆即用的方案。
4. 插 U 盘上电。串口预期出现（多行）：
   `starting USB...` → `... Storage Device(s) found`（至少 1）→ `Scanning usb 0:1...` → `Found U-Boot script /boot.scr` → 从 `usb 0:1` 依次读 `fnEnv.txt`、`uInitrd`、`Image`、DTB → `booti`。
5. 拔掉 U 盘（或 U 盘内无 `boot.scr`）时：U-Boot 扫描 USB 失败后回落到 `mmc1`（SD）→ `mmc0`（eMMC），继续执行 eMMC p1 的 `boot.scr`（正常启动）。没有启动菜单，也不支持运行中热插拔切换。

## 4. 限制与未验证项

- **未实机验证**：新增供电引脚的极性与时序、U 盘在 U-Boot 下能否枚举、`usb 0:1` 上 `fstype`/`load` ext4 或 FAT 的实际行为，均需实机串口日志确认。
- **成品 U-Boot 无法补供电**：若成品固件没有把 E11 的 USB 5V 打开，U 盘可能在 U-Boot 阶段枚举不到（串口 `0 Storage Device(s) found`）；此时需要刷入含 `usbboot.patch` 的自建 U-Boot（仍属实验，刷写前备份并确认 Maskrom 可恢复）或等待内核起来后再用 U 盘。
- 只要 U 盘插入，`usb start` 会带来一次枚举耗时（即使 U 盘不可启动也会先尝试再回落 eMMC）。
- 仅覆盖 U-Boot proper 的选择逻辑（SPL/DDR/BL31 无关）；不改 GPT/Release 默认流程。
- 测试 U 盘上的 rootfs 启动还依赖内核/initramfs 具备 xHCI + usb-storage + ext4 支持（内核配置未针对 USB 根专门实测）。
