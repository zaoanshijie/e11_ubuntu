# U-Boot 源码构建（实验性）

本目录用于说明和复现 **AIUniBOX E11 引导区（idbloader + U-Boot + ATF）从公开源码重建**。
结论：**可以重建**。工作区原本只有成品二进制 `images/cx3566z_boot_0x40_to_32mb.bin`，不含厂商源码；但成品可识别为 Rockchip vendor U-Boot 2017.09 的 `rk3568-radxa-e25` 配置，公开的 `radxa/u-boot`（2017.09 vendor 分支）与 `rockchip-linux/rkbin` 可以编译出同配置、同布局的新引导区。

> ⚠️ **源码构建产物尚未在 E11 实机上验证，当前仍以成品 `cx3566z_boot_0x40_to_32mb.bin` 为准。**
> 写 `0x00000040` 会整体替换 idbloader + U-Boot；写坏后系统内无法自修，只能靠 Maskrom 恢复（严重时需拆机短接 eMMC），详见 `docs/08-分区与刷机流程.md` §5 与 §9。

---

## 1. 成品 U-Boot 的反向识别依据

来源：实机串口日志（`ser.log`）与成品镜像解析：

| 项 | 成品值 | 依据 |
|---|---|---|
| 版本 | `U-Boot 2017.09-g1ffc68640a1-220414`（SPL/Proper 均为 Jun 01 2024 构建） | 串口日志与二进制字符串 |
| 板级配置 | FIT config `rk3568-radxa-e25`，`Model: Radxa E25 Carrier Board` | `u-boot.itb` FDT 与日志 |
| SPL 内 DDR | `v1.21-2d653b3476`（LPDDR4 1056MHz，2 GiB） | SPL 日志与 `idbloader` 字符串 |
| BL31 | `v1.44`（`v2.3-645-g8cea6ab0b`） | 日志与 `u-boot.itb` 内 `atf-*` 节点 |
| 布局 | `idbloader` 位于绝对 `0x40`（32 KiB）；`u-boot.itb` 位于绝对 `0x800000`（8 MiB） | 成品镜像偏移比对 |
| FIT 数据 | inline `data-offset` 布局（非 `data-position`） | FDT 节点属性 |
| 大小（成品） | `idbloader.img` 315,392 B；`u-boot.itb` 1,678,848 B；32 MiB 区域 blob 33,521,664 B | 成品文件 |

成品中的 U-Boot 版本 commit `1ffc68640a1` 在公开仓库中检索不到（应为厂商/内部构建），因此**无法做到逐字节复现**；只能复现同配置、同布局、同版本线的功能等价构建。

## 2. 使用的公开源码与版本

| 仓库 | 固定 commit | 说明 |
|---|---|---|
| `radxa/u-boot` | `cdbe95ed2fac1255bcc8ea8bf29ab58f3912174e`（2024-03-12，`next-dev`） | vendor 2017.09；含 `configs/radxa-e25-rk3568_defconfig` 与 `rk3568-radxa-e25.dts` |
| `rockchip-linux/rkbin` | `a8008bfe3c9296f6e44d5aa221e865e450ed921d`（2024-01-20） | 提供 `rk3566_ddr_1056MHz_v1.21.bin`（DDR `2d653b3476`，与成品一致）与 `rk3568_bl31_v1.44.elf` |

选择依据：commit 日期接近成品构建时间（2024-06-01），且该提交的 `RK3568MINIALL.ini`/`RK3568TRUST.ini` 正好指向 DDR v1.21 与 BL31 v1.44。

## 3. 构建方式

CI 中为独立 job `uboot`（`build.yml`），或本地 Ubuntu 24.04：

```bash
sudo apt-get install -y --no-install-recommends \
  build-essential bison flex bc libssl-dev libncurses-dev \
  device-tree-compiler gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu \
  python3 git curl ca-certificates patch
bash uboot/build-uboot.sh
```

脚本 `uboot/build-uboot.sh` 做了以下最小适配：

1. `radxa/u-boot` 的 `make.sh` 与 `decode_bl31.py` 仍写死 `python2`；改为 `python3`，并提供 `python2 -> python3` 命令垫片。
2. vendor `Makefile` 对全部目标加 `-Werror`；使用 `KCFLAGS=-Wno-error` 通过新 GCC 编译。
3. `RK3568MINIALL.ini` 默认是 `rk3568_ddr_1560MHz_v1.21.bin`（E25 5V 板配置）；按 E11 实测改为 `rk3566_ddr_1056MHz_v1.21.bin`。
4. `idbloader.img` 用 U-Boot 自带 `tools/mkimage -n rk3568 -T rksd -d <ddr>:spl/u-boot-spl.bin` 生成（`RKNS` 格式，与成品一致），不使用 `boot_merger` 生成的升级工具格式 loader。
5. `u-boot.itb` 从 `fit/u-boot.its` 以 `mkimage -f ... -E` 重新生成，得到与成品一致的 inline `data-offset` 布局（`fit/uboot.itb` 是 `-E -p 0x1000` 的 `data-position` 布局，不采用）。
6. `uboot/pack_uboot.py` 校验 `RKNS` / FIT / `rk3568-radxa-e25` / DDR `v1.21` / BL31 `v1.44` / `data-offset`（无 `data-position`）以及与 `E11_NETLOG` 开关一致的 netlog 标记，并组装 32 MiB 引导区 blob 与 manifest。
7. 应用 `uboot/netlog/`（`netlog.patch` + `e11_netlog.c/h`）：网络日志镜像**默认关闭**（`# CONFIG_E11_NETLOG is not set`），需要时编译期 `E11_NETLOG=1` + 运行期保存 env `e11netlog=1` 才启用，详见 §5；同时把 U-Boot DTS 的 `gmac1` 从 Radxa CM3I/E25 配置改成 E11 实际值（`GPIO4_C2` 复位、`gmac1m0` 引脚组、**`tx_delay=0x28`/`rx_delay=0x21`**、`vccio5 = vcc_1v8`、`status = "okay"`），`vdd_cpu` 改为 **SYR827@0x40**，并在 `rk3568-u-boot.dtsi` 给 `gmac1m0_*` 节点补 `u-boot,dm-pre-reloc`（否则 U-Boot 裁剪后的 DTB 会丢弃这些节点）；否则 U-Boot 自检只会报 `Net: No ethernet found.`。详见 §5。
8. 编译后按 `E11_NETLOG` 校验：启用时检查 `.config` 含 `CONFIG_E11_NETLOG=y`、`nm u-boot` 含 `e11_netlog_net_ready` 且 `u-boot.itb` 含 `e11netlog`；默认关闭时三者均不应存在。注意先把 `nm` 输出写到 `$WORK/u-boot.nm` 再 `grep -q`：`set -o pipefail` 下 `nm u-boot | grep -q` 会因 `grep` 提前退出、`nm` 收到 SIGPIPE（141）而误报（CI 上因输出较短偶然未触发，本地 4 vCPU 构建实测触发并已修复）。
9. 应用 `uboot/usbboot/`（`usbboot.patch`）：默认启动顺序改为 U 盘优先（`boot_targets=usb0 mmc1 mmc0 nvme0 …`），E25 DTS 增加 E11 USB-A 供电节点 `e11_vcc5v0_host`（**GPIO4_C4**，pinctrl bank4 pin20）并禁用 `led-sys`；`build-uboot.sh` / `pack_uboot.py` 校验 `boot_targets=usb0 mmc1 mmc0` 与 `e11_vcc5v0_host` 并拒绝旧错误节点。详见 §6。
10. 应用 `uboot/keymode/`（`keymode.patch`）：E25 DTS 的 `/adc-keys` 增加 E11 音量- 节点（`volumedown-key`，`KEY_VOLUMEDOWN`，297500 µV），`setup_download_mode()` 在音量+ 判断前先检测音量- 并执行 `rbrom`（写 BROM 下载标志后复位，经 SPL 进 Maskrom）；`build-uboot.sh` / `pack_uboot.py` 校验 `volumedown-key` 与 `download key (VOL-) pressed`。**音量+ 仍进 Loader，音量- 进 Maskrom**；成品引导区无此功能。详见 §9。
11. 应用 `uboot/bootfix/`（`bootfix.patch`，最后应用）：`rk3568.dtsi` 两个 DWC3 节点补 `maximum-speed = "super-speed"`；`board.c` 的 `misc_init_r()` 在 `CONFIG_ROCKCHIP_SET_ETHADDR=y` 时不再先写 CPUID 散列 MAC（否则 `rockchip_set_ethaddr()` 从 vendor storage 取真实 MAC 时会报 `Can't overwrite "ethaddr"`）；`fan53555_regulator.c` 的缺省 `vsel-gpios` 不再按错误打印。`build-uboot.sh` / `pack_uboot.py` 校验 `.config`、源码、`u-boot` ELF 与 `u-boot.dtb`；详见 §10 与 [`bootfix/README.md`](bootfix/README.md)。

> 本地复核（2026-12-22，4 vCPU x86_64 Ubuntu 24.04.5，经代理）：`bash uboot/build-uboot.sh` 约 **1 分 25 秒**，生成 `idbloader.img` 301,056 B、`u-boot.itb` 1,682,944 B、`e11-uboot-0x40_to_32mb.bin` 33,521,664 B 与 `out/uboot-manifest.txt`（含 netlog/GMAC 行），详见 `docs/06-构建与产物.md` §2.3。哈希随构建时间不同而不同；仍未实机刷写。

## 4. 产物与布局

以下为 2026-12-22 上半日的历史 CI 产物（含 netlog/E11 gmac1/usbboot，但 **usbboot 供电引脚是后来已纠正的错误 GPIO**；保留用于尺寸对照，**不要刷入**）。最新修正版需重新触发 CI 或本地构建（见 §6.2 本地构建记录）：

| 产物 | 大小 | SHA256 |
|---|---:|---|
| `idbloader.img` | 301,056 B | `194511d8f02944fb2e7e8d1e17c49719ea109d27133bc3358f28958ecf78623c` |
| `u-boot.itb` | **1,684,480 B** | `2b86bf4d8c8a9f25cf7b5ddbf91e8bdaddc15fb6486e898afaf404b5b9d776dc` |
| `e11-uboot-0x40_to_32mb.bin` | 33,521,664 B | `97dfb1aa28b0f5429083f1bb05bca150c792df4744c8807d8f96e203f6417a3f` |
| `uboot-manifest.txt` | 876 B | 记录源码 commit、netlog/GMAC 说明、blob 偏移与各文件 SHA256 |

此前 netlog 版（无 usbboot）[run `50960808460`](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/50960808460)：`idbloader.img` `9af71200…050a0`、`u-boot.itb` 1,682,944 B（`70071be5…5dec7`）、blob `db4d99ef…f1a394`。

（`idbloader.img` 的哈希每次构建不同，因为 SPL 版本字符串含构建时间。）

`e11-uboot-0x40_to_32mb.bin` 布局（对应 eMMC 从 `0x40` 扇区起的 32 MiB 区域）：

```
blob 偏移 0x000000  -> 绝对 eMMC 0x0040（32 KiB） : idbloader.img（RKNS：DDR v1.21 + 自编译 SPL）
blob 偏移 0x7f8000  -> 绝对 eMMC 0x800000（8 MiB）: u-boot.itb（FIT：uboot + atf-1..6 + fdt）
blob 大小 33,521,664 B = 32 MiB - 32 KiB
```

FIT 结构与成品一致：配置 `rk3568-radxa-e25`；节点 `uboot`（load `0x00a00000`）、`atf-1`（`0x00040000`）、`atf-2..6`、`fdt`；`atf-1..6` 大小与成品逐项相同（BL31 v1.44）。

### 与成品的差异（预期内）

| 项 | 成品 | 源码构建（无 netlog / netlog / 再加 usbboot） |
|---|---|---|
| 构建来源 | 内部 commit `1ffc68640a1`，2024-06-01 | 公开 commit `cdbe95ed2fac`，2026-12-22 构建 |
| 版本字符串 | `U-Boot 2017.09-g1ffc68640a1-220414` | `U-Boot 2017.09 (Dec 22 2026 - 07:37:51 +0000)`（SPL 同） |
| `idbloader.img` | 315,392 B | 301,056 B（SPL 编译体积较小） |
| `u-boot.itb` | 1,678,848 B（`uboot` 1,398,368 B） | 1,648,128 B → 1,682,944 B（netlog）→ **1,684,480 B**（+usbboot 6 供电节点/2 pinctrl 节点） |
| FIT 配置 / 布局 / DDR / BL31 | `rk3568-radxa-e25` / `data-offset` / v1.21 / v1.44 | 相同 |

两者不是逐字节相同；**功能是否完全等价必须实机验证**。当前 CI 构建已做静态核验（run `51001986838`）：`CONFIG_E11_NETLOG=y`、`nm u-boot` 含 `e11_netlog_net_ready`；`u-boot.itb` 含 `e11netlog`、`239.255.77.77`、`boot_targets=usb0 mmc1 mmc0 nvme0 mtd2 mtd1 mtd0 pxe dhcp`、`e11_vcc5v0_host` 字符串；FIT 内 DTB **159 节点**（netlog 版 149）：`/ethernet@fe010000` 为 `status = "okay"`、`reset-gpio = GPIO4_C2`、`tx_delay=0x4f`/`rx_delay=0x25`，5 个 `pinctrl-0` phandle 全部指向 `gmac1m0-*`；6 个 E11 供电节点 `regulator-fixed`/`regulator-boot-on` 齐全，`gpio` 分别为 gpio0 pin 6（GPIO0_A6）与 gpio3 pin 23/26/27/28/29（GPIO3_C7、GPIO3_D2..D5，flags 0 高有效），pinctrl-0 指向 `e11-vcc5v0-{host,vbus}-en`，`/led-sys` 为 disabled。以上均**未经实机验证**；且该段为 2026-12-22 上半日的历史产物（netlog 默认启用、错误 GPIO 供电），现行代码已改为 netlog 默认关闭、GPIO4_C4 供电。

## 5. U-Boot 日志网络镜像（UDP 组播，实验性，默认关闭）

> **配置开关（2026-12-23 起默认关闭）**：网络发串口日志会在 `initr_net` 阶段启动 GMAC 并等待链路，无网线时可能引入 PHY 协商等待。因此改为两层显式开关：
>
> 1. **编译期**：`E11_NETLOG=1 bash uboot/build-uboot.sh` 才会把 `CONFIG_E11_NETLOG=y` 写入 defconfig 并编译 `e11_netlog.o`；默认 `E11_NETLOG=0`，Kconfig `default n`，U-Boot 中不含任何 netlog 代码，串口输出不发往网络。
> 2. **运行期**：即使编译进 U-Boot，也只有在**已保存的 U-Boot 环境变量**中设置 `e11netlog=1`（或 `on` / `yes` / `y`）才会启用；默认不发送任何组播包、不做额外 `eth_init()` 等待。可用 `netlog` 命令查看状态，`netlog flush` 重试发送（需要先在 U-Boot 命令行 `setenv e11netlog 1; saveenv` 并重启，因为 env 在 `initr_net` 之前读取）。

启用后的目标：不接串口也能拿到 U-Boot 日志。做法是在 `common/console.c` 的 `putc()` 入口挂钩，把 U-Boot proper 打印的每个字符先写入 32 KiB 环形缓冲；在 `initr_net` 里 `eth_initialize()` 之后启动 GMAC、等待链路，然后把缓冲历史整段补发，之后每遇到换行即时发包。

固定参数（启用时代码内写死，不需要 IP / DHCP / ARP）：

| 项 | 值 |
|---|---|
| 目的组播 IP | `239.255.77.77` |
| 目的 UDP 端口 | `47777`（源端口同为 47777） |
| 目的组播 MAC | `01:00:5e:7f:4d:4d`（IPv4 组播映射，无需 ARP） |
| 源 IP（仅 IP 头字段） | `192.0.2.1`（TEST-NET-1） |
| 源 MAC 回退值 | `02:e1:1b:00:00:01`（仅当 U-Boot 没有有效 MAC 时） |
| 单包最大负载 | 1024 字节（原始文本，无额外协议头） |
| 接口 | E11 千兆网口（GMAC1 / RGMII，PHY 地址 0） |

### 5.1 覆盖范围与限制

- ✅ **U-Boot proper 的串口输出**：`putc()` 里能看到的全部内容，包括重定位前打印的 `U-Boot 2017.09 ...`、`Model:`、`PreSerial`、`DRAM: 2 GiB`、`Relocation Offset`（放在 `.data` 里，重定位不丢），以及之后的 MMC/USB/PMIC/启动脚本/`Starting kernel` 等。
- ❌ **SPL / DDR 训练 / BL31 输出**：发生在 U-Boot proper 之前，此时没有网络栈、GMAC 未初始化，闭源 DDR blob 也无法改；这段仍然只能看串口。
- ❌ **实时性**：链路协商（RGMII 自协商）通常要 1–3 秒，U-Boot 本身只跑不到 1 秒，所以早段日志是“先缓冲、`initr_net` 时一次性补发”，不是逐字实时。U-Boot 启动因此会被拉长约 1–3 秒（未插网线时会等到 PHY 自协商超时后继续启动）。
- ❌ 没有链路 / 网线未插时不会阻塞启动，日志留在缓冲里；`netlog flush` 命令可重试。默认关闭时不会启动 GMAC 等待链路；编译期启用后若需关闭，清空/不设置 `e11netlog`（或设为 `0`/`off`/`no`），已保存的环境变量才会在 `initr_net` 前生效。
- ⚠️ GMAC 在 U-Boot 下的引脚/复位/RGMII 延时取自内核 `rk3566-e11.dts`，**尚未在实机验证**；若 PHY 初始化失败，串口会打印 `phy_connect()`/`No link` 等错误，串口行为不受影响。

### 5.2 主机端接收

Linux / Windows 均可用纯 Python 脚本（仓库内 `uboot/netlog/recv.py`）：

```bash
python3 uboot/netlog/recv.py                 # 打印到终端
python3 uboot/netlog/recv.py --out uboot.log # 同时追加写入文件
python3 uboot/netlog/recv.py --timeout 30    # 30 秒无数据退出
```

也可用 socat（Linux）：

```bash
socat -u UDP4-RECVFROM:47777,reuseaddr,ip-add-membership=239.255.77.77:0.0.0.0 - > uboot.log
```

或 Wireshark 抓包过滤 `udp.port == 47777`（网卡需要能收到组播；跨交换机时确认 IGMP snooping/组播转发开启，或直接用抓包口）。

### 5.3 构建侧实现位置

- `uboot/netlog/e11_netlog.c`、`uboot/netlog/e11_netlog.h`：环形缓冲、组播发送、`netlog flush` 命令（`netlog` 无参数打印当前状态）。
- `uboot/netlog/netlog.patch`：改 `common/console.c`（挂 `putc`）、`common/board_r.c`（`initr_net` 触发）、`configs/radxa-e25-rk3568_defconfig`（`CONFIG_CMD_NET=y` + `# CONFIG_E11_NETLOG is not set`）、`drivers/misc/{Kconfig,Makefile}`（`default n`）、`cmd/source.c`（`boot.scr` 长度表兼容）、`arch/arm/dts/rk3568-radxa-cm3i.dtsi`（E11 gmac1）、`arch/arm/dts/rk3568-u-boot.dtsi`（给 `gmac1m0_*` 引脚组加 `u-boot,dm-pre-reloc`，否则 U-Boot 裁剪后的 DTB 会丢掉 m0 节点、`pinctrl-0` 变成悬空 phandle）。
- `uboot/build-uboot.sh`：`E11_NETLOG`（默认 `0`）决定是否把 defconfig 切到 `CONFIG_E11_NETLOG=y`，并据此校验 `.config`/`nm u-boot`；`uboot/pack_uboot.py` 的 `--netlog` 据此校验 `u-boot.itb` 是否含 `e11netlog`，并在 `uboot-manifest.txt` 记录 `netlog=disabled` 或 `netlog=enabled`。

> **发布说明（2026-12-22 修正）**：`v0.1.0`~`v0.1.2` 的 Release 资产**未包含**自建 U-Boot（构建产物只在 Actions artifact `e11-uboot`），Release 内仅有原厂 `cx3566z_boot_0x40_to_32mb.bin`。已修正 `.github/workflows/build.yml`：`release.needs` 增加 `uboot`，并把 `idbloader.img`、`u-boot.itb`、`e11-uboot-0x40_to_32mb.bin`、其 `.sha256` 与 `uboot-manifest.txt` 复制进 Release 并复核校验和。已发布版本需重新打 tag 才会带上。

> **实机首跑修正（2026-12-22 22:13，用户提供 `ser.log`）**：这是自建 U-Boot 首次在 E11 上运行。日志确认 SPL/DDR/BL31 正常、`Net: eth1: ethernet@fe010000`（GMAC1 修正生效）、`starting USB...` 扫描两个 XHCI 控制器；但加载 `boot.scr` 后立即 `Unknown command '▒…' → SCRIPT FAILED`，随后落到 PXE/DHCP 目标，每次 PHY 自动协商超时（约 4~5 秒）循环，表现为卡住。根因：本 2017.09 vendor 树的 `cmd/source.c` 只把 `IMAGE_PARAM_INVAL`（`0xffffffff`）当 legacy script 长度表终止符，而 Ubuntu 24.04 的 `u-boot-tools mkimage` 生成的 `boot.scr` 用 `0` 终止（`00 00 08 e5 00 00 00 00`），导致源码指针越过脚本落到随机内存；成品 U-Boot 可接受该格式，故以前正常。修复：`netlog.patch` 同时接受 `0` 与 `0xffffffff` 两种终止符；`usbboot.patch` 的 `BOOT_TARGET_DEVICES()` 只保留 `USB → MMC(1/0)`（`boot_targets=usb0 mmc1 mmc0`），不再回退 PXE/DHCP/NVMe/MTD，避免协商超时循环。修正版尚未重编验证；`eth1` 的 PHY 协商超时只在无网线/链路 down 时出现，不阻塞脚本启动。

## 6. U 盘优先启动（usbboot，实验性）

目标：插入可启动 U 盘时从 U 盘启动，否则从 eMMC 启动。结论分两层：

- **成品 U-Boot 的默认启动顺序已经是 U 盘优先**：成品 `cx3566z_boot_0x40_to_32mb.bin` 内默认环境为
  `boot_targets=usb0 mmc1 nvme0 nvme1 mmc0 mtd2 mtd1 mtd0 pxe dhcp`；实机 `ser.log` 也先输出 `starting USB...`、`scanning usb for storage devices...`，再扫 `mmc 0:1` 并加载 `/boot.scr`。
- 但仅靠成品还不够：① 旧 `boot.cmd.in` 写死 `load mmc 0:1`，U 盘上的 `boot.scr` 仍会回读 eMMC 的内核/DTB；② E25 配置不驱动 E11 的 USB-A 供电引脚 **GPIO4_C4**（原厂 `vcc5v0-host-regulator`；早期误写为 GPIO0_A6/GPIO3_C7/D2..D5，已纠正），U 盘可能无法枚举；③ 自建源码默认顺序 `boot_targets=nvme0 mmc1 mmc0 … usb0`，eMMC 在 USB 之前。

本次改动：

1. `boot/boot.cmd.in`：按 distro boot 导出的 `devtype`/`devnum`/`distro_bootpart` 加载 `fnEnv.txt`/`uInitrd`/`Image`/DTB（无这些变量时回退 `mmc 0:1`）；`fnEnv.txt` 可用 `rootpart=` 覆盖默认的 eMMC p2 `root=`。
2. `uboot/usbboot/usbboot.patch`：重排 `include/configs/rockchip-common.h` 的 `BOOT_TARGET_DEVICES`（USB → MMC1/0 → NVMe → MTD → RKNAND → PXE → DHCP）；在 `arch/arm/dts/rk3568-radxa-e25.dts` 增加 **1 个** E11 USB-A 供电 fixed regulator `e11_vcc5v0_host`（**GPIO4_C4**，boot-on，`regulators_enable_boot_on()` 在 `usb start` 前拉高）和对应 pinctrl 节点，禁用 E25 的 `led-sys`（E11 的 GPIO0_C1 是 codec pdn）。
3. `build-uboot.sh` / `pack_uboot.py`：校验 `u-boot` 与 `u-boot.itb` 内含 `boot_targets=usb0 mmc1 mmc0` 和 `e11_vcc5v0_host`，并拒绝旧错误节点。

| | 默认 `boot_targets` |
|---|---|
| 成品 `cx3566z` | `usb0 mmc1 nvme0 nvme1 mmc0 mtd2 mtd1 mtd0 pxe dhcp` |
| 自建（补丁前） | `nvme0 mmc1 mmc0 mtd2 mtd1 mtd0 usb0 pxe dhcp` |
| 自建（`usbboot.patch` 后） | `usb0 mmc1 mmc0 nvme0 mtd2 mtd1 mtd0 pxe dhcp` |

修正后本地构建（2026-12-22，4 vCPU x86_64 Ubuntu 24.04.5，未刷机）：`u-boot.itb` **1,683,968 B**（sha256 `9248a234…dbe430`）、`e11-uboot-0x40_to_32mb.bin` 33,521,664 B（sha256 `5b45cea2…2271a6`）、`idbloader.img` 301,056 B。FIT 内 DTB 校验：`/e11-vcc5v0-host` 的 `gpio = <gpio4 0x14 0>`（`/pinctrl/gpio@fe770000` pin20）、pinctrl bank4 pin20、`/led-sys` disabled；`vccio5 = vcc_1v8`、`gmac1 tx_delay=0x28/rx_delay=0x21`、`syr827@40`。历史错误版（1,684,480 B，`97dfb1aa…`）仅保留为记录，禁止刷入。

**U 盘制作、串口预期、`rootpart` 用法与全部限制见 [`usbboot/README.md`](usbboot/README.md)。** 关键限制：必须使用新版 `boot.scr`（v0.1.1 Release 的旧脚本仍写死 eMMC）；U 盘文件系统需 ext4 或 FAT32（不支持 exFAT/NTFS）；未插/无可启动脚本时自动回落 eMMC；根文件系统默认仍是 eMMC p2。**以上电源引脚与 U 盘实测均未在 E11 上验证。**

## 7. 如何刷入（仅实验，风险自负）

前置条件：

1. 已按 `docs/07-验证与回退.md` 完成全盘备份，且手头有成品 `bootloader/cx3566z_boot_0x40_to_32mb.bin` 可回刷。
2. 已确认 Maskrom 恢复路径可用（RKDevTool「高级功能 → 进入 Maskrom」；必要时能拆机短接 eMMC），否则不要写引导区。
3. 当前系统能正常启动时，**没有必须替换 U-Boot 的理由**；该构建主要用于后续定制（默认关闭的 netlog 日志镜像、原生接受裸 initrd、E11 化板级 DTS）。

步骤（保持标准镜像的 GPT / p1 / p2 / p3 不变）：

1. 从最新 CI run 的 artifact `e11-uboot`（或本地 `out/`）获取修正后的 `e11-uboot-0x40_to_32mb.bin`，核对随附 `.sha256`；历史 run `51001986838` 的 `97dfb1aa…` 含错误 GPIO，禁止使用。
2. 进 Loader 模式（`docs/08-分区与刷机流程.md` §5）；若已刷过带 `keymode` 补丁的自建 U-Boot，也可断电按住「电源 + 音量-」上电直接进 Maskrom（§9）。
3. RKDevTool 仅加一行：地址 `0x00000040`，文件 `e11-uboot-0x40_to_32mb.bin`，名字如 `uboot`，勾选并启用「强制按地址写」；不要勾其他行。
4. 执行并等待完成，重启观察串口（`ttyS2 1500000 8N1`）。
5. 预期串口：DDR v1.21 训练输出 → `U-Boot SPL 2017.09 (Dec 22 2026 ...)` → `U-Boot 2017.09 (Dec 22 2026 ...)`、`Model: Radxa E25 Carrier Board` → `Net:   eth0: ethernet@fe010000` → 先 `starting USB...`（`usb0` 优先；无 U 盘则回落）→ 从启动介质读取 `/boot.scr`；后续 kernel 仍使用 v0.1.1 的 boot 镜像（`uInitrd`）。默认配置下主机运行 `python3 uboot/netlog/recv.py` **不会收到数据**；只有按 §5 用 `E11_NETLOG=1` 编译并保存 `e11netlog=1` 后才会收到组播日志。
6. 若失败：用 Maskrom 写回成品 `bootloader/cx3566z_boot_0x40_to_32mb.bin` 到 `0x00000040`；再不行按 `docs/08-分区与刷机流程.md` §5.2/§9 处理。

## 8. 后续可选方向（未做）

- 把 `rk3568-radxa-e25` 替换为 E11 自有 DTS（`Model: AIUniBOX E11`、串口/网络/LED 等），避免 U-Boot 自检找不到 E25 的 PMIC 外设；当前 netlog 只对 `gmac1` 做了 E11 覆盖，USB 供电放在 E25 板级文件里。
- 实机验证 usbboot（USB 供电/枚举、U 盘 ext4 与 FAT32、USB 根启动）及 netlog/GMAC。
- 在 U-Boot 中直接支持裸 `initrd.img`（当前仍沿用 `uInitrd`）。
- 增加 U-Boot 环境变量默认值（固定 `bootcmd` 为读取 p1 `/boot.scr`，减少当前 stock 流程里先尝试 Android/FIT 分区的等待与报错）。
- 让 netlog 支持 SPL 阶段（需要把 DDR 训练 blob 换成自定义实现，不现实）；实机验证 netlog 与 GMAC RGMII 参数。

## 9. 按键启动模式（keymode：音量+ → Loader，音量- → Maskrom，2026-12-23）

自编译 U-Boot 默认应用 `uboot/keymode/keymode.patch`：

- **音量+**：保持原有路径 `rockchip_dnl_key_pressed()` → `download` → `rockusb`（Loader / Rockusb，RKDevTool 显示「发现一个 LOADER 设备」）。
- **音量-**：`setup_download_mode()` 新增 `key_is_pressed(key_read(KEY_VOLUMEDOWN))`，命中后打印 `download key (VOL-) pressed... entering maskrom (bootrom) download mode...` 并执行 `rbrom`（PMUGRF `0xfdc20200 = 0xEF08A53C` 后复位），SPL `check_back_to_brom_dnl_flag()` 返回 BootROM，进入 USB Maskrom（RKDevTool 显示「发现一个 MASKROM 设备」）。
- 参数：E11 原厂 ADC 阈值 297500 µV（12 位 raw ≈677，U-Boot 窗口 ±120；10 位 ≈169，窗口 ±30），与现有音量+ 窗口（9 µV → raw 0，窗口 [0,120]/[0,30]）不重叠。

**限制**：成品引导区 `cx3566z_boot_0x40_to_32mb.bin` 无法修改（`/adc-keys` 只有 `volumeup-key`），仍只支持音量+ 进 Loader；音量- → Maskrom 依赖 U-Boot proper 正常跑到 `board_late_init()`（与音量+ 同级前提）。详见 [`keymode/README.md`](keymode/README.md)。**截至 2026-12-23 仅完成源码/构建脚本修改，待 CI 编译与实机验证。**

> **发布说明（2026-12-23）**：`v0.1.4` Release 起包含 keymode 补丁（音量+ → Loader、音量- → Maskrom）与默认关闭 netlog 的 U-Boot；`v0.1.3` 及更早资产不含 keymode。

## 10. 启动日志清理（bootfix，2026-12-23）

`v0.1.4` 在 E11 实机完整启动日志中暴露三条源码级固定告警（`ser.log`，另见 `docs/11-v0.1.4日志分析与修正.md`），由 `uboot/bootfix/bootfix.patch` 修正（在 `keymode.patch` 之后应用，顺序应用测试无冲突/fuzz）：

- `## Error: Can't overwrite "ethaddr"` / `"eth1addr"`：`misc_init_r()` 的 `rockchip_setup_macaddr()` 先写 CPUID SHA256 派生的 MAC，随后 `board_late_init()` 的 `rockchip_set_ethaddr()` 无法覆盖 write-once 的 `ethaddr`。修正为 `CONFIG_ROCKCHIP_SET_ETHADDR=y` 时不调用前者，由后者从 vendor storage 读取原厂 MAC 单次写入（读不到时仍按原逻辑随机生成并写回）。
- `Bus dwc3@fcc00000 / dwc3@fd000000: usb maximum-speed not found`：`rk3568.dtsi` 的两个 `snps,dwc3` 节点补 `maximum-speed = "super-speed"`（两个控制器均为 USB 3.0）。
- `vsel-gpios- not found! Error: -2`：`fan53555_regulator_ofdata_to_platdata()` 对缺省的可选 GPIO 报错；改为仅在错误不是 `-ENOENT` 时打印。E11 使用 `fcs,suspend-voltage-selector = <1>`，无 VSEL GPIO。

`build-uboot.sh` 在编译后校验 `.config` 含 `CONFIG_ROCKCHIP_SET_ETHADDR=y`、`u-boot` 含 `vsel-gpios not found`、`u-boot.dtb` 含 `maximum-speed`/`super-speed`；`pack_uboot.py` 校验 `u-boot.itb` 并写 manifest `bootfix=...`。**未实机刷写验证**；若系统内按旧 MAC 绑定了 DHCP 租约/固定 IP，刷入后需同步更新。ATF `No OPTEE provided`、vendor `No misc partition`/`No resource partition`、`dmc_fsp failed`、logo 预留提示等仍保留，见 [`bootfix/README.md`](bootfix/README.md)。
