# 按键启动模式（keymode：音量+ → Loader，音量- → Maskrom）

> 更新日期：2026-12-23。仅适用于**源码编译的 U-Boot**（`uboot/build-uboot.sh` 已默认应用本补丁，`v0.1.4` Release 起随发布资产提供）；成品 `cx3566z_boot_0x40_to_32mb.bin` 无法修改，仍只有「音量+ → Loader」逻辑。**尚未在设备上实测两种按键。**

## 目标

| 上电时按住 | 结果 | 说明 |
|---|---|---|
| **音量+**（与电源键一起） | **Loader**（Rockusb，RKDevTool「发现一个 LOADER 设备」） | 保持原有行为不变 |
| **音量-**（与电源键一起） | **Maskrom**（BootROM 下载，RKDevTool「发现一个 MASKROM 设备」） | 本补丁新增 |
| 都不按 | 正常启动（U 盘优先，回落 eMMC） | 不变 |

「电源」键只是硬件上电动作，U-Boot 不检测它；上电后按住对应音量键即可。

## 实现

### 1. U-Boot DTS 增加音量- 按键节点

`arch/arm/dts/rk3568-radxa-e25.dts` 原 `/adc-keys` 只有 Radxa 的 `volumeup-key`（`press-threshold-microvolt = <9>`）。补丁在 `/adc-keys` 下追加 E11 原厂阈值定义的音量-：

```dts
volumedown-key {
	u-boot,dm-spl;
	linux,code = <KEY_VOLUMEDOWN>;      /* 114 */
	label = "volume down";
	press-threshold-microvolt = <297500>;
};
```

阈值来自原厂 DTB `/adc-keys/vol-down-key`（SARADC 通道 0，`keyup-threshold-microvolt = <1800000>`；旧仓库实机标定也是 297500 µV）。U-Boot `drivers/input/adc_key.c` 会按 `mV / (vref / range)` 换算成原始 ADC 值（12 位下约 677），`key-uclass.c` 再给 `±120`（10 位时 `±30`）的原始值窗口，对 E11 音量-（297500 µV）与音量+（1750 µV → 现有 9 µV 阈值窗口 [0,120]）都安全，不会互相误判；麦克风键约 2231、松开为 4095，也不在窗口内。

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

### 3. 构建与校验

`build-uboot.sh` 在 `netlog.patch` → `usbboot.patch` 之后应用 `keymode.patch`，并做源码与产物校验：

- 源码：`rk3568-radxa-e25.dts` 含 `volumedown-key`，`boot_rkimg.c` 含 `KEY_VOLUMEDOWN`；
- 编译后：`u-boot` ELF 含 `download key (VOL-) pressed`，`u-boot.dtb` 含 `volumedown-key`；
- `pack_uboot.py`：`u-boot.itb` 必须含 `volumedown-key` 与 `download key (VOL-) pressed`，否则拒绝出包；`uboot-manifest.txt` 增加 `keymode=VOL+ -> Loader (Rockusb); VOL- -> Maskrom (rbrom)`。

## 使用与预期串口

1. 断电，Type-C 接电脑；
2. 按住「电源 + 音量-」再插 12V（或保持按住 5 秒）；
3. 若接串口，应看到 `download key (VOL-) pressed... entering maskrom (bootrom) download mode...`，随后设备自动复位并枚举为 MASKROM（RKDevTool 底部显示「发现一个 MASKROM 设备」）；
4. 之后按 `docs/08-分区与刷机流程.md` §5.2/§6 用 `MiniLoaderAll.bin` 或直接按地址刷写。

音量+ 进 Loader 的步骤与原来相同（`docs/08` §5.1），预期串口仍是 `download key pressed... entering download mode...`。

## 限制与注意

- **只有自编译 U-Boot 有该功能**；成品引导区 `cx3566z_boot_0x40_to_32mb.bin` 内没有 `volumedown-key` 节点和 `KEY_VOLUMEDOWN` 检测，仍只能用音量+ 进 Loader（或短接/损坏 idbloader 进 BootROM Maskrom）。
- 音量- → Maskrom 走的是「U-Boot proper 检测 → rbrom 写标志 → 复位 → BootROM」路径，因此**前提是 U-Boot proper 能正常跑到 `board_late_init()`**（与音量+ 进 Loader 的前提相同）。若 idbloader/U-Boot 损坏，会由 BootROM 自行进入 Maskrom，或按键无效，需拆机/短接兜底。
- 同时按住音量+ 与音量- 的 ADC 分压结果不再对应任何单键阈值，行为未验证；代码优先级为音量- 优先（先判断 `KEY_VOLUMEDOWN`）。
- U-Boot 只在 `setup_download_mode()` 读一次按键（略晚于上电），按键需保持到该时刻；电量不足或上电后过早松手可能检测不到。
- `rbrom` 是软复位，PMUGRF 标志正常情况下可保持；如设备当时由 USB（Maskrom/loader）直接启动导致 bootsource 为 USB，则 `check_back_to_brom_dnl_flag()` 会清除标志，此时不复位进 Maskrom。正常 12V 启动不受影响。

## 故障排查

| 现象 | 排查 |
|---|---|
| 按音量- 仍正常进系统 | 确认刷的是带 keymode 的新版 `e11-uboot-0x40_to_32mb.bin`（manifest 应含 `keymode=`）；确认按键保持到 U-Boot 启动完成；对比串口日志 |
| 按音量+ 进了 Maskrom 而非 Loader | 两个键在 U-Boot 的 ADC 阈值窗口几乎不重叠，先确认是否刷错 U-Boot 或按键粘连；用 `netlog` 以外的串口输出确认打印的是 `(VOL-)` 还是 `key pressed` |
| 两个键都无效 | 检查 `fdtget u-boot.dtb /adc-keys` 子节点与 `u-boot-manifest.txt`；必要时用 Maskrom + `MiniLoaderAll.bin` 或短接恢复 |

## 修改文件清单

| 文件 | 作用 |
|---|---|
| `uboot/keymode/keymode.patch` | 修改 `rk3568-radxa-e25.dts`（`volumedown-key`）与 `boot_rkimg.c`（`KEY_VOLUMEDOWN` → `rbrom`） |
| `uboot/build-uboot.sh` | 应用 `keymode.patch` 并做源码/二进制校验 |
| `uboot/pack_uboot.py` | 校验 `u-boot.itb` 含 `volumedown-key` 与 `download key (VOL-) pressed`，写 manifest |

## CI 构建验证（2026-12-23，run `51258550865`，commit `ae06caa`）

`U-Boot 源码编译（vendor 2017.09）` job 通过（其余内核/rootfs/image job 当时仍在运行）。下载 artifact `e11-uboot` 静态核对：

- `u-boot.itb` 1,649,664 B，SHA256 `752fe9ab03df8416ab21a67efda79fd27abf6182ac0783c70b0f43c459846fd1`
- `e11-uboot-0x40_to_32mb.bin` 33,521,664 B，SHA256 `1c11bd1650b92a1d4d0626715ba11ffc3058d2ea4c4faf1e011009260a6da871`
- `idbloader.img` 301,056 B，SHA256 `c7f153b3d5edc54a91b3181045374974f964dbf951e40c5bb1ccc463bda39edf`
- FIT 内 U-Boot DTB 解析：`/adc-keys/volumeup-key` 为 `linux,code=115`、`press-threshold-microvolt=9`（未改）；新增 `/adc-keys/volumedown-key` 为 `linux,code=114`、`press-threshold-microvolt=297500`、`u-boot,dm-spl`、`label="volume down"`。
- 字符串检查：`volumedown-key` 1 次、`download key (VOL-) pressed` 1 次；`boot_targets=usb0 mmc1 mmc0`、`e11_vcc5v0_host` 保留；`e11netlog` 0 次（netlog 默认关闭）；`uboot-manifest.txt` 含 `keymode=VOL+ -> Loader (Rockusb); VOL- -> Maskrom (rbrom)`。

**仍未实机刷写/按键验证。**
