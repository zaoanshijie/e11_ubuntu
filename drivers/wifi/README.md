# wifi：RTL8822ES（88x2es）驱动说明

E11 的 WiFi 芯片为 **Realtek RTL8822ES**（SDIO `024C:A822`）。主线 `rtw88` 的 SDIO 表只有 8822BS/8822CS，不含 8822ES；旧项目实测使用 Realtek 官方 out-of-tree 驱动 `88x2es`（版本 `v5.15.0.1-36-g081fbcc78.20221018_COEX20220722-0000`），移植到 6.18 后工作正常（扫描 29 AP、无 IQK/DACK 报错）。

**本仓库不包含该驱动源码与固件**（第三方许可、体积原因）。请自行获取：

```bash
git clone --depth 1 --branch RTL8822ES_RTL8822CS-VE_WiFi_linux_v6.1-20260513 \
  https://github.com/Cohen0415/rtl8822cs-driver.git 88x2es-src
```

DTS 侧无需改动（CX3566-Z 基线的 `sdmmc1`、`sdio_pwrseq`、`wifi_enable_h`、`wifi-vbat` hog 与 E11 一致）。

## 6.1 → 6.18 必须修改的 API（旧项目实测清单）

| # | 位置 | 修改 |
|---|---|---|
| 1 | `Makefile`（约 402 处）、`hal/phydm/phydm.mk`、`hal/phydm/sd4_phydm_2_kernel.mk`、`rtl8822e.mk` | `EXTRA_CFLAGS` → `ccflags-y` |
| 2 | `include/osdep_service_linux.h` | `from_timer(pt, in, timer)` → `container_of(in, _timer, timer)`；`del_timer_sync` → `timer_delete_sync`；`del_timer` → `timer_delete` |
| 3 | `core/crypto/sha256.c/.h` | `hmac_sha256` → `rtw_hmac_sha256`（避免与内核 `include/crypto/sha2.h` 撞名） |
| 4 | `os_dep/linux/os_intfs.c` | `strlcpy` → `strscpy`（5 处） |
| 5 | `os_dep/linux/ioctl_cfg80211.c` | 适配 5 个 cfg80211 回调签名；`change_beacon` 中 `info->xxx` → `info->beacon.xxx`（3 处） |

编译选项（源码自带预配）：`CONFIG_RTL8822ES=m`、`CONFIG_RTL8822E=y`、`CONFIG_SDIO_HCI=y`。

## 构建与安装

```bash
make -C <linux-6.18.70-src> ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- M=$PWD/88x2es-src modules
aarch64-linux-gnu-strip --strip-debug 88x2es-src/88x2es.ko
```

设备端（Ubuntu rootfs）：

1. `88x2es.ko` → `/lib/modules/6.18.70/extra/`，执行 `depmod -a`。
2. 固件 `rtl8822es_fw`、`rtl8822es_config` 从原厂 vendor 分区提取，放 `/lib/firmware/`（不随仓库分发）。
3. `/etc/modprobe.d/88x2es.conf`：

```
options 88x2es rtw_power_mgnt=0
blacklist aic8800_fdrv
blacklist aic8800_btlpm
blacklist rtw88_8822cs
blacklist rtw88_8822bs
```

4. systemd 服务（示例）：

```ini
[Unit]
Description=E11 RTL8822ES WiFi
After=systemd-modules-load.service
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/sbin/modprobe 88x2es
ExecStart=/sbin/ip link set wlan0 up
[Install]
WantedBy=multi-user.target
```

5. 验证：`dmesg | grep -i -E "8822|rtw"`、`iw dev wlan0 scan | head`、`nmcli device wifi connect <SSID> password <KEY>`。

## 验收与注意事项

- 扫描结果应有多 AP 且信号正常（旧实测 −27 dBm @ 5240 MHz）；`txpower` 读数异常（−100 dBm）不影响使用。
- 固件缺失会导致 probe 失败；MAC 来自 efuse，不应写死。
- 若只做有线启动验证，可暂不安装 88x2es。
