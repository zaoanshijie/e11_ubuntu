# 按键启动模式（keymode：音量+ → Loader，音量- → Maskrom）

> 更新日期：2026-12-29。仅适用于**源码编译的 U-Boot**（`uboot/build-uboot.sh` 已默认应用本补丁，`v0.1.4` Release 起随发布资产提供）；成品 `cx3566z_boot_0x40_to_32mb.bin` 无法修改，仍只有「音量+ → Loader」逻辑。**实机验证**：v0.1.6 及更早自建 U-Boot 的按键窗口未按实机 ADC 值标定，音量+/音量- 均无法进入下载模式（2026-12-28 两份串口日志）；本页阈值已按实机测量修正（v0.1.7 起）；2026-12-29 实机复测确认：音量+ 进 Loader、音量- 进 Maskrom 均正常。

## 目标

| 上电时按住 | 结果 | 说明 |
|---|---|---|
| **音量+**（与电源键一起） | **Loader**（Rockusb，RKDevTool「发现一个 LOADER 设备」） | 保持原有行为不变 |
| **音量-**（与电源键一起） | **Maskrom**（BootROM 下载，RKDevTool「发现一个 MASKROM 设备」） | 本补丁新增 |
| 都不按 | 正常启动（U 盘优先，回落 eMMC） | 不变 |

「电源」键只是硬件上电动作，U-Boot 不检测它；上电后按住对应音量键即可。

## 实机 ADC 标定（2026-12-28）

设备 Linux 下用 `adc-keys` 驱动采样 `/sys/bus/iio/devices/iio:device0/in_voltage0_raw` 与 `/dev/input/event1` 得到：

| 按键 | Linux key code | 按下 raw（10 位） | 松开 raw | Linux 电压换算（×1800/1024） |
|---|---|---:|---:|---:|
| 音量+ | 115 (`KEY_VOLUMEUP`) | **31** | 1023 | ~54.5 mV |
| 音量- | 114 (`KEY_VOLUMEDOWN`) | **253** | 1023 | ~444.7 mV |

U-Boot 的判断链路（`radxa-e25-rk3568_defconfig` 未启用 `CONFIG_SARADC_ROCKCHIP_V2`，故 10 位、`margin = 30`）：

- `drivers/input/adc_key.c`：`adcval = press-threshold-microvolt / (1800000 / 1024) = uV / 1757`（整数除法）；
- `drivers/input/key-uclass.c`：`min = adcval - 30`、`max = adcval + 30`，`adcval <= max && adcval >= min` 才认为按下。

之前的阈值与实机完全对不上，导致两键都失败：

| 按键 | 旧阈值 | 旧 `adcval` / 窗口 | 实测 raw | 结果 |
|---|---|---:|---:|---|
| 音量+ | 9 µV（Radxa E25 上游值） | 0 / [0, 30] | 31 | 差 1，**未命中** |
| 音量- | 297500 µV（原厂 DTB 值） | 169 / [139, 199] | 253 | 差 54，**未命中** |

Linux `adc-keys` 之所以能用，是因为主线驱动按「离哪个阈值最近」归类而不是固定窗口，旧阈值只是碰巧最近项正确；本次同时把内核 DTS 阈值改为实测量，避免临界误判。

## 实现

### 1. U-Boot DTS 标定音量+/音量- 阈值

`arch/arm/dts/rk3568-radxa-e25.dts` 的 `/adc-keys` 节点改为（`keyup-threshold-microvolt = <1800000>` 不变）：

```dts
volumeup-key {
	u-boot,dm-spl;
	linux,code = <KEY_VOLUMEUP>;       /* 115 */
	label = "volume up";
	press-threshold-microvolt = <55000>;   /* /1757 = 31，窗口 1..61 */
};

volumedown-key {
	u-boot,dm-spl;
	linux,code = <KEY_VOLUMEDOWN>;     /* 114 */
	label = "volume down";
	press-threshold-microvolt = <445000>;  /* /1757 = 253，窗口 223..283 */
};
```

- 音量+：55000 µV / 1757 = 31 → 窗口 [1, 61]（实测 31 居中）。
- 音量-：445000 µV / 1757 = 253 → 窗口 [223, 283]（实测 253 居中）。
- 两窗口相距 >130 raw，不重叠；空闲 raw=1023 不在任何窗口内。麦克风键（980000 µV → ~557）未在 U-Boot 中定义。

### 2. U-Boot `setup_download_mode()` 先检测音量-

`arch/arm/mach-rockchip/boot_rkimg.c` 的 `setup_download_mode()` 在原有 `rockchip_dnl_key_pressed() || is_hotkey(HK_ROCKUSB_DNL)` 判断之前加入：

```c
#if defined(CONFIG_DM_KEY)
	if (key_is_pressed(key_read(KEY_VOLUMEDOWN))) {
		printf("download key (VOL-) pressed... entering maskrom (bootrom) download mode...\n");
		run_command("rbrom", 0);
	}
#endif
```

- `CONFIG_DM_KEY=y`、`CONFIG_ADC_KEY=y` 已在 `radxa-e25-rk3568_defconfig` 中启用。
- `rbrom` 是 `U_BOOT_CMD_ALWAYS` 无条件编译的已有命令：向 PMUGRF boot-mode 寄存器 `0xfdc20200` 写入 `BOOT_BROM_DOWNLOAD = 0xEF08A53C` 后 `do_reset()`。
- 复位后 SPL 最早期的 `save_boot_params()` → `check_back_to_brom_dnl_flag()` 读到该标志，`longjmp(BROM_BOOT_ENTER_DNL)` 使 BootROM 直接进入 USB Maskrom 下载模式。与 `download` 失败自动回退 `rbrom` 是同一条已验证路径。
- 音量+ 的后续分支完全不动：`rockchip_dnl_key_pressed()` → `download`（Rockusb / Loader）。

### 3. 内核 DTS 阈值同步（`dts/rk3566-e11.dts`）

- `vol-up-key`：`1750` → `54500` µV（raw 31 × 1800/1024 ≈ 54.5 mV）
- `vol-down-key`：`297500` → `445000` µV（raw 253 → ~444.7 mV）
- `mic-mute-key`：保持 `980000` µV。

### 4. 构建与校验

`build-uboot.sh` 在 `netlog.patch` → `usbboot.patch` 之后应用 `keymode.patch`，并做源码与产物校验：

- 源码：`rk3568-radxa-e25.dts` 含 `volumedown-key`，`boot_rkimg.c` 含 `KEY_VOLUMEDOWN`；
- 编译后：`u-boot` ELF 含 `download key (VOL-) pressed`，`u-boot.dtb` 含 `volumedown-key`；
- `pack_uboot.py`：`u-boot.itb` 必须含 `volumedown-key` 与 `download key (VOL-) pressed`，否则拒绝出包；`uboot-manifest.txt` 增加 `keymode=VOL+ -> Loader (Rockusb); VOL- -> Maskrom (rbrom)`。

## 使用与预期串口

1. 断电，Type-C 接电脑（可选接串口 1500000 8N1 看日志）；
2. **先按住音量键不松**，再上电/插 12V，保持按住至少 10 秒（`setup_download_mode()` 在 U-Boot 启动后段的 `board_late_init()` 才读键，上电到该点约 3–6 秒）；
3. 若接串口：
   - 音量-：`download key (VOL-) pressed... entering maskrom (bootrom) download mode...`，随后自动复位并枚举为 MASKROM（RKDevTool 底部显示「发现一个 MASKROM 设备」）；
   - 音量+：`download key pressed... entering download mode...`（Rockusb / Loader）；
4. 之后按 `docs/08-分区与刷机流程.md` §5.2/§6 用 `MiniLoaderAll.bin` 或直接按地址刷写。

## 实机失败记录（2026-12-28，旧阈值 U-Boot）

用户分别提交音量+（`ser1.log`）与音量-（`ser2.log`）上电日志：两份日志 U-Boot/内核均正常启动到登录，串口均无 `download key` 打印；随后 Linux 采样确认按下 raw 分别为 31 / 253，旧窗口 [0,30] / [139,199] 均未命中，见上表。该结论与「按住时间不足」无关，属于阈值标定错误；按实测修正后再做按住至少 10 秒的现场复测。

## 限制与注意

- **只有自编译 U-Boot 有该功能**；成品引导区 `cx3566z_boot_0x40_to_32mb.bin` 内没有 `volumedown-key` 节点和 `KEY_VOLUMEDOWN` 检测，仍只能用音量+ 进 Loader（或短接/损坏 idbloader 进 BootROM Maskrom）。
- 音量- → Maskrom 走的是「U-Boot proper 检测 → rbrom 写标志 → 复位 → BootROM」路径，因此**前提是 U-Boot proper 能正常跑到 `board_late_init()`**（与音量+ 进 Loader 的前提相同）。若 idbloader/U-Boot 损坏，会由 BootROM 自行进入 Maskrom，或按键无效，需拆机/短接兜底。
- 同时按住音量+ 与音量- 的 ADC 分压结果不再对应任何单键阈值，行为未验证；代码优先级为音量- 优先（先判断 `KEY_VOLUMEDOWN`）。
- U-Boot 只在 `setup_download_mode()` 读一次按键（`board_late_init()` 时点，略晚于上电），按键需保持到该时刻；上电后过早松手可能检测不到。
- `rbrom` 是软复位，PMUGRF 标志正常情况下可保持；如设备当时由 USB（Maskrom/loader）直接启动导致 bootsource 为 USB，则 `check_back_to_brom_dnl_flag()` 会清除标志，此时不复位进 Maskrom。正常 12V 启动不受影响。
- Linux 内核阈值本身不影响 Loader/Maskrom 进入；本次同步修正只为让 `adc-keys` 归类与实测电压一致。

## 故障排查

| 现象 | 排查 |
|---|---|
| 按音量- 仍正常进系统 | 确认刷的是 v0.1.7+ 且含新阈值的 U-Boot（FIT dtb 中 `volumeup-key` 55000、`volumedown-key` 445000）；确认先按住再上电并保持 ≥10 秒；对比串口有无 `download key` 打印 |
| 按音量+ 进了 Maskrom 而非 Loader | 先确认刷入的 U-Boot 版本；两窗口不重叠，正常不会误判；检查是否按错键或按键粘连 |
| 两个键都无效 | 串口进 U-Boot 控制台执行 `fdt print /adc-keys` 核对阈值；必要时用 Maskrom + `MiniLoaderAll.bin` 或短接恢复 |

## 修改文件清单

| 文件 | 作用 |
|---|---|
| `uboot/keymode/keymode.patch` | 修改 `rk3568-radxa-e25.dts`（音量+ 阈值 55000 µV + `volumedown-key` 445000 µV）与 `boot_rkimg.c`（`KEY_VOLUMEDOWN` → `rbrom`） |
| `dts/rk3566-e11.dts` | 内核 `adc-keys` 阈值同步为实测值（54500 / 445000 µV） |
| `uboot/build-uboot.sh` | 应用 `keymode.patch` 并做源码/二进制校验 |
| `uboot/pack_uboot.py` | 校验 `u-boot.itb` 含 `volumedown-key` 与 `download key (VOL-) pressed`，写 manifest |

## CI 构建验证（2026-12-23，run `51258550865`，commit `ae06caa`）

`U-Boot 源码编译（vendor 2017.09）` job 通过（其余内核/rootfs/image job 当时仍在运行）。下载 artifact `e11-uboot` 静态核对：

- `u-boot.itb` 1,649,664 B，SHA256 `752fe9ab03df8416ab21a67efda79fd27abf6182ac0783c70b0f43c459846fd1`
- `e11-uboot-0x40_to_32mb.bin` 33,521,664 B，SHA256 `1c11bd1650b92a1d4d0626715ba11ffc3058d2ea4c4faf1e011009260a6da871`
- `idbloader.img` 301,056 B，SHA256 `c7f153b3d5edc54a91b3181045374974f964dbf951e40c5bb1ccc463bda39edf`
- FIT 内 U-Boot DTB 解析：`/adc-keys/volumeup-key` 为 `linux,code=115`、`press-threshold-microvolt=9`（未改）；新增 `/adc-keys/volumedown-key` 为 `linux,code=114`、`press-threshold-microvolt=297500`、`u-boot,dm-spl`、`label="volume down"`。
- 字符串检查：`volumedown-key` 1 次、`download key (VOL-) pressed` 1 次；`boot_targets=usb0 mmc1 mmc0`、`e11_vcc5v0_host` 保留；`e11netlog` 0 次（netlog 默认关闭）；`uboot-manifest.txt` 含 `keymode=VOL+ -> Loader (Rockusb); VOL- -> Maskrom (rbrom)`。

（以上为旧阈值产物；v0.1.7 的阈值修正已由 CI run `52307910633` 构建，用户于 2026-12-29 实机复测通过。）
