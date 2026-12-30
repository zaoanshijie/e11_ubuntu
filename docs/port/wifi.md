# RTL8822ES WiFi｜双频扫描通过

**来源**：[Cohen0415/rtl8822cs-driver 固定提交](https://github.com/Cohen0415/rtl8822cs-driver/tree/73e2a48b7632eeb9a78195d328e1fae39d9fc8ef)、[适配脚本](../../drivers/wifi/prepare-618.py)。仓库名不能代替 SDIO ID；旧机为 024C:A822。

**移植**：最初 18 项 cfg80211 错误，按 6.18.70 头文件调整 16 个回调、两处通知。在干净源码副本上指定 WIFI_SRC 指向 rtl8822cs，执行 `bash scripts/build-lab-drivers.sh`，核对 88x2es.ko 的 alias 和 vermagic。提交 2207e59、1542d7a。

**实测**：临时装载后可扫到 2.4/5 GHz 各 16/19 条，NM 却为 unavailable。补 wpasupplicant 并仅重新接管 wlan0 后为 disconnected，扫描 11/21 条，有线默认路由未变。镜像补的是依赖，不是驱动自启。

**待办**：有线保底下测试受控 AP 的关联、DHCP、吞吐和断线恢复，观察蓝牙共存；核清源码及固件许可后再做冷启动。扫描不代表可联网。
