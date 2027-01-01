# E11 系统 MAC 来源核对 · 诊断预览 1

适用于 E11、Ubuntu USB、Linux 6.18.70、Linux06 主 FIT。基于 RC6 main 535c2e8。本次没有固件、网络配置或系统镜像更新。仅旧机在线，新机只核对原厂备份。

## 如何检查

下载同版 `e11_mac_audit.py` 到目标 E11，在设备上运行 `sudo python3 -I e11_mac_audit.py`。需要 Python 3、ethtool；内核日志不可用时初始化比对返回 null。只读 /dev/mmcblk0 的 0x380000 起 256 KiB，按 RC6 的槽结构检查版本、目录、容量与尾版本，取最高有效版本；非空坏槽直接报错。结构通过不代表原厂真实性。只检查 eth0、wlan0；不写设备，不改网络，不输出原始地址、SN 或日志。不要在其他机型或 eMMC 编号不同的设备套用。

`current`、`permanent` 和两个设备树属性列出相等的 Vendor 字段；空数组表示有地址但未命中，null 表示无可用读数。`same` 比较当前与 ethtool -P；后者是驱动报告值，不能单独证明烧录来源。`valid` 仅检查 6 字节非零单播；`assign_type` 是 Linux addr_assign_type。`random_warning_seen` 只覆盖当前 dmesg 可见范围。

## 旧机实测与解释

- 引导区核对前后均与 RC5 实测基线相同。当前 Vendor V3，ID 3 为连续两组 6 字节。旧机恢复前 V2 的第一组与恢复后相同，第二组在恢复时换成背标值。不能把恢复后的匹配当成独立原厂样本。
- `eth0` 已连接，st_gmac，assign_type=0。当前、永久、运行设备树 mac-address 和 local-mac-address 四者均等于 ID 3 第一组，不是旧机背标。第一组是本地管理地址，第二组是全局管理格式；新机原厂备份 V10 也有这一位特征，未验证其系统选址。
- 原因：Rockchip `arch/arm/mach-rockchip/board.c:rockchip_set_ethaddr()` 把两组依次写入 ethaddr、eth1addr；`common/fdt_support.c` 按 ethernet 别名修补设备树。E11 DTS 的 ethernet0 指向 gmac1（运行节点 /ethernet@fe010000）。控制器编号 1 不等于以太网别名索引 1。无效 LAN 可能触发启动固件随机生成并写回，不能用擦除实验推断原厂值。
- `wlan0` 未关联，rtl88x2es，assign_type=0。当前、永久和 rtw_macaddr_cfg 初始化日志一致，不命中 ID 2、ID 3 任一组或 ID 4。rtw_initmac 未指定，未见随机回退警告。`hal/hal_com.c:hal_config_macaddr()` 优先读取 efuse/EEPROM 数据，`os_dep/linux/sdio_intf.c` 将 HAL 地址交给 `core/rtw_ieee80211.c:rtw_macaddr_cfg()`，后者允许显式覆盖。与硬件地址路径一致，未独立读出芯片 eFuse。旧机 ID 2 是背标推算值，不能证明原厂曾写错。未覆盖关联后、扫描随机化及跨冷启动稳定性。
- 未枚举蓝牙控制器，不能核验 ID 4。新机原厂备份中 ID 2、4 分别相对 ID 3 第二组差 -20000、+20000；旧机由同样公式恢复，不计第二份证据。

## 验证和策略

离线交叉核对旧机 V2、V3、新机 V10 与 RC6 解析结果；截短、全 00、全 FF、坏头均拒绝。旧机通过已核验 SSH 在内存执行。默认保持系统现状，不自动覆盖有线或无线地址。若要试用背标地址，先建立串口回退，避免 DHCP 地址改变导致管理连接丢失。后续区分有线映射策略与 WiFi 关联策略，单独验证连接前后、重启及冲突情况。
