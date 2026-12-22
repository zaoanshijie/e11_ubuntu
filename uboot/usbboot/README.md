# U 盘优先启动（usbboot，实验性）

目标：**插入可启动 U 盘时从 U 盘启动，否则从 eMMC 启动**。

结论分两层：

- 引导顺序：**成品 U-Boot 已经是 U 盘优先**。从成品镜像 `bootloader/cx3566z_boot_0x40_to_32mb.bin` 提取的默认环境为
  `boot_targets=usb0 mmc1 nvme0 nvme1 mmc0 mtd2 mtd1 mtd0 pxe dhcp`（`distro_bootcmd` 依次执行 `bootcmd_usb0`、`mmc1`、`mmc0` …），
  实机 `ser.log` 也显示先 `starting USB...` 再 `Scanning mmc 0:1...`。
- 本补丁解决三个实际问题（2026-12-22 按原厂 Android DTB 更正引脚）：
  1. 旧 `boot/boot.cmd.in` 全部写死 `load mmc 0:1 ...`。即使 U 盘的 `/boot.scr` 被加载，内核/initrd/DTB 仍从 eMMC p1 读，等于没有从 U 盘引导；
  2. E11 蓝色 USB-A 口的 5V 开关是 **GPIO4_C4（高有效，原厂 `vcc5v0-host-regulator`）**，成品 U-Boot 使用 Radxa E25 配置不会驱动它；早期补丁误用了 GPIO0_A6（实为面板 reset）与 GPIO3_D2..D5（实为未用/CX3566-Z 引脚），已纠正；
  3. 自建 U-Boot 源码（`radxa/u-boot@cdbe95ed2fac`）默认 `boot_targets=nvme0 mmc1 mmc0 mtd2 mtd1 mtd0 usb0 pxe dhcp`，eMMC 反而在 USB 之前。

本次已修复代码与 DTS 并完成本地构建/静态校验；**全部未在 E11 实机验证**。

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
| `include/configs/rockchip-common.h` | `BOOT_TARGET_DEVICES()` 只保留 **USB → MMC(1/0)**（2026-12-22 22:20 修正：去掉 PXE/DHCP/NVMe/MTD/RKNAND，避免脚本失败后卡在 PHY 协商循环） |
| `arch/arm/dts/rk3568-radxa-e25.dts` | 追加 **1 个** E11 USB-A 供电 fixed regulator `e11_vcc5v0_host`（GPIO4_C4，`u-boot,dm-pre-reloc`、`regulator-boot-on`、`enable-active-high`、pinctrl bank4 pin20），标记 `&gpio4` 为 `u-boot,dm-pre-reloc`；禁用 E25 的 `led-sys`（E11 的 GPIO0_C1 是 ACM8623 pdn，不是系统 LED） |

供电节点（与内核 `dts/rk3566-e11.dts` 一致；`board_init()` 的 `regulators_enable_boot_on()` 会在 `usb start` 前拉高 GPIO4_C4；U-Boot 里 USB-A 口走 `dwc3@fd000000` + `usb2phy0_host`）：

| 节点 | GPIO | 用途 |
|---|---|---|
| `/e11-vcc5v0-host` | **GPIO4_C4**（pinctrl `<4 RK_PC4 RK_FUNC_GPIO>`） | USB-A host 5V 开关（同时是 `usb2phy0_host` 供电；高有效） |

Type-C VBUS（GPIO4_C5）由 HUSB311 策略控制，**不在 U-Boot 强制打开**，避免与 Type-C role 冲突。

`boot_targets` 改动前后：

| | 默认 `boot_targets` |
|---|---|
| 成品 `cx3566z`（2024-06-01，`1ffc68640a1`） | `usb0 mmc1 nvme0 nvme1 mmc0 mtd2 mtd1 mtd0 pxe dhcp` |
| 自建（修改前，`cdbe95ed2fac`） | `nvme0 mmc1 mmc0 mtd2 mtd1 mtd0 usb0 pxe dhcp` |
| 自建（应用 `usbboot.patch` 后） | `usb0 mmc1 mmc0`（无网络/其它回退） |

### 1.3 构建与打包校验

- `uboot/build-uboot.sh`：应用 `usbboot.patch`；编完后在 `u-boot` 二进制中 `grep -aF 'boot_targets=usb0 mmc1 mmc0'`，防止补丁未生效；同时校验 `cmd/source.c` 接受两种 legacy script 长度表终止符。
- `uboot/pack_uboot.py`：校验 `u-boot.itb` 内包含 `boot_targets=usb0 mmc1 mmc0` 与 `e11_vcc5v0_host`，并拒绝仍含旧版 `e11_vcc5v0_vbus` / `e11_usb_hub_pwren` / `e11_usb_host3_pwren` 节点。

## 2. 本地构建与静态校验（2026-12-22，4 vCPU x86_64 Ubuntu 24.04.5，未刷机）

| 产物 | 结果 |
|---|---|
| `idbloader.img` | 301,056 B，sha256 `3c70af939432e4d76ad8886c17e2328be5c3181ec07ae01cb4856a03a7121e0b` |
| `u-boot.itb` | **1,683,968 B**（旧错误版 1,684,480 B），sha256 `9248a234a590685cc48c5dc7ecb5890a04cfc97d9374bd135f7dc31ca3dbe430` |
| `e11-uboot-0x40_to_32mb.bin` | 33,521,664 B，sha256 `5b45cea23e7aa850935d998e9bf7047dbb1578607efe670d385f51f33d2271a6` |

> 哈希仅对应本次本地构建（源码包经 GitHub API 缓存，SPL/FIT 时间戳不同会使哈希与 CI 不同）。

FIT 内 U-Boot DTB 解析确认：

- `boot_targets=usb0 mmc1 mmc0`（无 PXE/DHCP/NVMe/MTD 回退）；
- `/e11-vcc5v0-host`：`compatible = "regulator-fixed"`、`regulator-name = "e11_vcc5v0_host"`、`regulator-boot-on`、`enable-active-high`；`gpio = <0x10000060 0x14 0x00>` 指向 `/pinctrl/gpio@fe770000`（GPIO4）pin 20（PC4）；`pinctrl-0` 指向 `/pinctrl/e11-usb/e11-vcc5v0-host-en`，pins 为 `<0x04 0x14 0x00>`；
- 不再存在旧版 GPIO0_A6/GPIO3_C7/GPIO3_D2..D5 供电节点；
- `/led-sys` 为 `status = "disabled"`（不把 GPIO0_C1 当 E25 系统 LED 驱动）；
- GMAC1：`status = "okay"`、`tx_delay = <0x28>`、`rx_delay = <0x21>`、reset `gpio4 RK_PC2`、`vccio5-supply = vcc_1v8`；
- PMIC：CPU 供电节点改为 `syr827@40`（`silergy,syr827`）。

## 3. 制作可启动 U 盘

前置：

- 使用**本次改动之后构建的 `boot.scr`**（CI 的 `e11-image` artifact 或重新执行 `build-image.sh` 后的 `out/`；v0.1.1/v0.1.2 Release 里的旧 `boot.scr` 仍写死 `mmc 0:1`，放到 U 盘上仍会去读 eMMC 的 Image/DTB）；
- 成品 U-Boot 或应用 `usbboot.patch` 后的自建 U-Boot；建议插**蓝色 USB-A（USB 3.0）**口（`usb@fd000000`）；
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
   - **完整 U 盘根系统**：再准备第二个 ext4 分区放入 rootfs，并在 U 盘 `fnEnv.txt` 增加 `rootpart=/dev/sda2`（或该分区独立的 `PARTUUID=...`）。
     ⚠️ 当前 rootfs 的 `/etc/fstab` 以 `LABEL=e11root` 挂 `/`；若 U 盘 p2 是从 eMMC p2 原样克隆，二者 `PARTUUID` 与卷标都相同，会冲突。需同时改 U 盘 p2 的卷标、`PARTUUID` 以及其 `/etc/fstab`，该路径**未验证**。
4. 插 U 盘上电。串口预期出现（多行）：
   `starting USB...` → `... Storage Device(s) found`（至少 1）→ `Scanning usb 0:1...` → `Found U-Boot script /boot.scr` → 从 `usb 0:1` 依次读 `fnEnv.txt`、`uInitrd`、`Image`、DTB → `booti`。
5. 拔掉 U 盘（或 U 盘内无 `boot.scr`）时：U-Boot 扫描 USB 失败后回落到 `mmc1`（SD）→ `mmc0`（eMMC），继续执行 eMMC p1 的 `boot.scr`（正常启动）。没有启动菜单，也不支持运行中热插拔切换。

## 4. 限制与未验证项

- **未实机验证**：GPIO4_C4 上电时序/U 盘枚举、`usb 0:1` 上 `fstype`/`load` ext4 或 FAT 的实际行为，均需实机串口日志确认。
- **成品 U-Boot 无法补供电**：成品固件没有把 E11 的 USB-A 5V（GPIO4_C4）打开，U 盘可能在 U-Boot 阶段枚举不到（串口 `0 Storage Device(s) found`）；此时需要刷入含 `usbboot.patch` 的自建 U-Boot（仍属实验，刷写前备份并确认 Maskrom 可恢复）或等内核起来后再用 U 盘。
- 只要 U 盘插入，`usb start` 会带来一次枚举耗时（即使 U 盘不可启动也会先尝试再回落 eMMC）。
- 仅覆盖 U-Boot proper 的选择逻辑（SPL/DDR/BL31 无关）；不改 GPT/Release 默认流程。
- 测试 U 盘上的 rootfs 启动还依赖内核/initramfs 具备 xHCI + usb-storage + ext4 支持（内核配置未针对 USB 根专门实测）。
