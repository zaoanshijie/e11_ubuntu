# RTL8822ES WiFi｜双频扫描通过

**来源**：[Cohen0415/rtl8822cs-driver 固定提交](https://github.com/Cohen0415/rtl8822cs-driver/tree/73e2a48b7632eeb9a78195d328e1fae39d9fc8ef)、[适配脚本](../../drivers/wifi/prepare-618.py)。仓库名不能代替 SDIO ID；旧机为 024C:A822。

**移植**：最初 18 项 cfg80211 错误，按 6.18.70 头文件调整 16 个回调、两处通知。在干净源码副本上指定 WIFI_SRC 指向 rtl8822cs，执行 `bash scripts/build-lab-drivers.sh`，核对 88x2es.ko 的 alias 和 vermagic。提交 2207e59、1542d7a。

**实测**：临时装载后可扫到 2.4/5 GHz 各 16/19 条，NM 却为 unavailable。补 wpasupplicant 并仅重新接管 wlan0 后为 disconnected，扫描 11/21 条，有线默认路由未变。镜像补的是依赖，不是驱动自启。

## 本地 USB 镜像选配

在独立的 Linux 构建目录使用上面指定的驱动仓库。将 `E11_WIFI_REPO` 设为已有 Git 仓库根目录，需包含固定提交及其 `rtl8822cs` 子目录。构建使用该提交的归档，不读取未提交的驱动改动。驱动声明 GPL，未将独立厂商固件或驱动源码引入本仓库。RC8 从固定提交的 GPL 驱动目录编译，随附该目录的源码归档。

```bash
E11_WIFI_REPO=/path/to/rtl8822cs-driver bash scripts/build-kernel.sh full
bash scripts/build-rootfs.sh
bash scripts/build-image.sh
python3 tools/dev/check-usb-wifi.py out
```

RC8 CI 显式选配，手工构建需设置上述变量。打包位置为 `extra/88x2es.ko`，依赖 depmod 的 SDIO 别名自动加载。AIC 通用 SDIO 模块也匹配 WLAN 类设备，应检查 sysfs 的实际 driver。检查工具使用 Python 3.11+、gdisk、fdisk、e2fsprogs、kmod、zstd 和 util-linux，在输出目录内临时解压并检查普通文件，无需挂载或接入实盘。

详见[启动和无线复测](../verification-20270101.md)。待使用独立 U 盘验收整机冷启动、受控 AP 的关联、DHCP、吞吐和断线恢复，观察蓝牙共存。扫描不代表可联网。
