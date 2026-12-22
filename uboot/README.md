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
  python3 git curl ca-certificates
bash uboot/build-uboot.sh
```

脚本 `uboot/build-uboot.sh` 做了以下最小适配：

1. `radxa/u-boot` 的 `make.sh` 与 `decode_bl31.py` 仍写死 `python2`；改为 `python3`，并提供 `python2 -> python3` 命令垫片。
2. vendor `Makefile` 对全部目标加 `-Werror`；使用 `KCFLAGS=-Wno-error` 通过新 GCC 编译。
3. `RK3568MINIALL.ini` 默认是 `rk3568_ddr_1560MHz_v1.21.bin`（E25 5V 板配置）；按 E11 实测改为 `rk3566_ddr_1056MHz_v1.21.bin`。
4. `idbloader.img` 用 U-Boot 自带 `tools/mkimage -n rk3568 -T rksd -d <ddr>:spl/u-boot-spl.bin` 生成（`RKNS` 格式，与成品一致），不使用 `boot_merger` 生成的升级工具格式 loader。
5. `u-boot.itb` 从 `fit/u-boot.its` 以 `mkimage -f ... -E` 重新生成，得到与成品一致的 inline `data-offset` 布局（`fit/uboot.itb` 是 `-E -p 0x1000` 的 `data-position` 布局，不采用）。
6. `uboot/pack_uboot.py` 校验 `RKNS` / FIT / `rk3568-radxa-e25` / DDR `v1.21` / BL31 `v1.44` / `data-offset`（无 `data-position`），并组装 32 MiB 引导区 blob 与 manifest。

## 4. 产物与布局

最近一次成功的构建：run [`50955566920`](https://github.com/zaoanshijie/e11_ubuntu/actions/runs/50955566920)（`main` commit `4f355ef5`），artifact **`e11-uboot`**：

| 产物 | 大小 | SHA256 |
|---|---:|---|
| `idbloader.img` | 301,056 B | `25cee031d75fb98f7f66396343edc4301f3385b375b4d85fa88a61b25939f017` |
| `u-boot.itb` | 1,648,128 B | `a4f8c22dab6e80c8672d9bc9777cf40190e6b582c533bfc4315136c7c74f0d16` |
| `e11-uboot-0x40_to_32mb.bin` | 33,521,664 B | `ef3ff2eb2ad287393466fdc63494152f33052e61b0854b64a989e59a53fa9760` |
| `uboot-manifest.txt` | 739 B | 记录源码 commit、blob 偏移与各文件 SHA256 |

`e11-uboot-0x40_to_32mb.bin` 布局（对应 eMMC 从 `0x40` 扇区起的 32 MiB 区域）：

```
blob 偏移 0x000000  -> 绝对 eMMC 0x0040（32 KiB） : idbloader.img（RKNS：DDR v1.21 + 自编译 SPL）
blob 偏移 0x7f8000  -> 绝对 eMMC 0x800000（8 MiB）: u-boot.itb（FIT：uboot + atf-1..6 + fdt）
blob 大小 33,521,664 B = 32 MiB - 32 KiB
```

FIT 结构与成品一致：配置 `rk3568-radxa-e25`；节点 `uboot`（load `0x00a00000`）、`atf-1`（`0x00040000`）、`atf-2..6`、`fdt`；`atf-1..6` 大小与成品逐项相同（BL31 v1.44）。

### 与成品的差异（预期内）

| 项 | 成品 | 源码构建 |
|---|---|---|
| 构建来源 | 内部 commit `1ffc68640a1`，2024-06-01 | 公开 commit `cdbe95ed2fac`，2026-12-22 构建 |
| 版本字符串 | `U-Boot 2017.09-g1ffc68640a1-220414` | `U-Boot 2017.09 (Dec 22 2026 - 02:37:40 +0000)`（SPL 同） |
| `idbloader.img` | 315,392 B | 301,056 B（SPL 编译体积较小） |
| `u-boot.itb` | 1,678,848 B（`uboot` 1,398,368 B） | 1,648,128 B（`uboot` 1,368,064 B；FDT 23,000 vs 22,988 B） |
| FIT 配置 / 布局 / DDR / BL31 | `rk3568-radxa-e25` / `data-offset` / v1.21 / v1.44 | 相同 |

两者不是逐字节相同；**功能是否完全等价必须实机验证**。

## 5. 如何刷入（仅实验，风险自负）

前置条件：

1. 已按 `docs/07-验证与回退.md` 完成全盘备份，且手头有成品 `bootloader/cx3566z_boot_0x40_to_32mb.bin` 可回刷。
2. 已确认 Maskrom 恢复路径可用（RKDevTool「高级功能 → 进入 Maskrom」；必要时能拆机短接 eMMC），否则不要写引导区。
3. 当前系统能正常启动时，**没有必须替换 U-Boot 的理由**；该构建主要用于后续定制（如 netconsole、原生接受裸 initrd、E11 化板级 DTS）。

步骤（保持标准镜像的 GPT / p1 / p2 / p3 不变）：

1. 从 run `50955566920` 下载 artifact `e11-uboot`，核对
   `sha256sum -c e11-uboot-0x40_to_32mb.bin.sha256`（期望 `ef3ff2eb…fa9760`）。
2. 进 Loader 模式（`docs/08-分区与刷机流程.md` §5）。
3. RKDevTool 仅加一行：地址 `0x00000040`，文件 `e11-uboot-0x40_to_32mb.bin`，名字如 `uboot`，勾选并启用「强制按地址写」；不要勾其他行。
4. 执行并等待完成，重启观察串口（`ttyS2 1500000 8N1`）。
5. 预期串口：DDR v1.21 训练输出 → `U-Boot SPL 2017.09 (Dec 22 2026 ...)` → `U-Boot 2017.09 (Dec 22 2026 ...)`、`Model: Radxa E25 Carrier Board` → 读取 `/boot.scr`；后续 kernel 仍使用 v0.1.1 的 boot 镜像（`uInitrd`）。
6. 若失败：用 Maskrom 写回成品 `bootloader/cx3566z_boot_0x40_to_32mb.bin` 到 `0x00000040`；再不行按 `docs/08-分区与刷机流程.md` §5.2/§9 处理。

## 6. 后续可选方向（未做）

- 把 `rk3568-radxa-e25` 替换为 E11 自有 DTS（`Model: AIUniBOX E11`、串口/网络/LED 等），避免 U-Boot 自检找不到 E25 的 PMIC 外设。
- 打开 netconsole，或在 U-Boot 中直接支持裸 `initrd.img`（当前仍沿用 `uInitrd`）。
- 增加 U-Boot 环境变量默认值（固定 `bootcmd` 为读取 p1 `/boot.scr`，减少当前 stock 流程里先尝试 Android/FIT 分区的等待与报错）。
