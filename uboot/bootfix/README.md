# 启动日志清理（bootfix：ethaddr 覆盖报错、DWC3 maximum-speed、可选 VSEL GPIO）

> 更新日期：2026-12-23。适用于**源码编译的 U-Boot**（`v0.1.4` 引导区在 E11 实机首次完整启动日志中暴露以下告警）。
> 成品 `cx3566z_boot_0x40_to_32mb.bin` 无法修改；**修改版尚未实机验证**。

## 背景（v0.1.4 实机日志）

以下三处提示不是启动失败原因，但会在每次上电污染串口日志，其中 ethaddr 一项还会让 U-Boot / Linux 使用 CPUID 散列生成的 MAC 而不是原厂写入 vendor storage 的 MAC：

| 日志 | 根因 | 修正 |
|---|---|---|
| `## Error: Can't overwrite "ethaddr"` / `"eth1addr"` + `## Error inserting ... errno=1` | U-Boot `misc_init_r()` 里的 `rockchip_setup_macaddr()` 先按 CPUID SHA256 写入 `ethaddr`/`eth1addr`；随后 `board_late_init()` 的 `rockchip_set_ethaddr()` 从 vendor storage 读到真实 MAC 时，`ethaddr` 已被 U-Boot 环境标记为 write-once（`mo`），`env_set()` 失败。 | `CONFIG_ROCKCHIP_SET_ETHADDR=y` 时 `misc_init_r()` 不再调用 `rockchip_setup_macaddr()`，由 `rockchip_set_ethaddr()` 单次写入 vendor storage 的真实 MAC（读不到时仍按原逻辑随机生成并写回 vendor storage）。 |
| `Bus dwc3@fcc00000: usb maximum-speed not found`、`Bus dwc3@fd000000: ...` | U-Boot DWC3 generic 驱动对每个 `snps,dwc3` 节点调用 `usb_get_maximum_speed()`，vendor `rk3568.dtsi` 未写 `maximum-speed`，返回 `USB_SPEED_UNKNOWN` 并 `pr_err`。 | `rk3568.dtsi` 两个 DWC3 节点增加 `maximum-speed = "super-speed";`（E11 两个控制器均为 USB 3.0）。 |
| `vsel-gpios- not found! Error: -2` | `fan53555_regulator_ofdata_to_platdata()` 把可选 GPIO `vsel-gpios` 缺失当作 `dev_err` 打印；E11 的 RK809/SYR827 没有 VSEL GPIO（用 `fcs,suspend-voltage-selector` 固定选择寄存器）。 | 仅当错误不是 `-ENOENT` 时打印错误，并修正提示文字。 |

## 补丁内容

`uboot/bootfix/bootfix.patch`（在 `netlog.patch` → `usbboot.patch` → `keymode.patch` 之后应用，三处 hunk 与前面补丁不冲突）：

1. `arch/arm/dts/rk3568.dtsi`：`usbdrd_dwc3`、`usbhost_dwc3` 增加 `maximum-speed = "super-speed"`。
2. `arch/arm/mach-rockchip/board.c`：`misc_init_r()` 的 `rockchip_setup_macaddr()` 加 `#ifndef CONFIG_ROCKCHIP_SET_ETHADDR` 保护。
3. `drivers/power/regulator/fan53555_regulator.c`：`vsel-gpios` 仅在非 `-ENOENT` 时 `dev_err`。

`build-uboot.sh` 在 `keymode.patch` 后应用并校验：源码含 `maximum-speed = "super-speed"`、`#ifndef CONFIG_ROCKCHIP_SET_ETHADDR`、`ret && ret != -ENOENT`；编译后 `.config` 含 `CONFIG_ROCKCHIP_SET_ETHADDR=y`，`u-boot` ELF 含 `vsel-gpios not found`，`u-boot.dtb` 含 `maximum-speed`/`super-speed`。`pack_uboot.py` 校验 `u-boot.itb` 含 `super-speed` 与 `vsel-gpios not found`，并在 manifest 写入 `bootfix=...`。

## 预期效果与限制

- 刷入含本补丁的自建 U-Boot 后，串口日志不再出现上述三条报错；`Net: eth1: ethernet@fe010000` 使用的 MAC 来自 vendor storage（原厂 MAC 区域），Linux 通过 `fdt_fixup_ethernet` 继承同一 MAC。**注意：从旧版（CPUID 散列 MAC）升级后，若系统内 DHCP 租约/固定 IP 绑定旧 MAC，需要同步更新；可用 `ip link show eth0` 核对新 MAC。**
- 仍存在的 U-Boot / ATF 噪声（未在本补丁处理）：`No misc partition`/`FIT: No boot partition`/`No resource partition`（vendor boot_rkimg 的 Android 资源分区探测，对主 GPT 镜像无意义）、`Failed to get scmi clk dev`/`dmc_fsp failed`、`WARNING: No OPTEE provided by BL2 boot loader`/`Error initializing runtime service opteed_fast`（BL31 启用 OP-TEE SPD 但 FIT 未带 BL32；不影响正常启动）、`can't found rockchip,drm-logo` 等 logo 预留提示。
- **未实机验证**：补丁只做源码顺序应用与静态校验；需下次 CI 重编 `e11-uboot` 后在设备上确认日志与 MAC 来源。
