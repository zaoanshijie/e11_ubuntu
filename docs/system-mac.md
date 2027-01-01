# E11 系统 MAC 来源核对 · 诊断预览 4

## RC4：让 GMAC1 在启动时取第二组地址

只改 Linux 设备树别名，不改变网卡名称、NetworkManager 配置、U-Boot 或 Vendor Storage。适用范围：已验收 Linux06 主 FIT、Linux 6.18.70 USB、net.ifnames=0。Linux06 按别名后缀从 ethaddr / eth1addr 修补设备树。`ethernet1` 表示索引 1，并不要求 Linux 创建 eth1。**第二组只在确认与本机背标相符时才称为背标地址。** 不保证其他引导器按同样规则处理，也不保证第二组损坏时自动回退第一组。

构建（Linux，安装 device-tree-compiler，包括 fdtget；两种构建不要同时共用源码树）：

```bash
OUT="$PWD/out/lan1" bash scripts/build-kernel.sh dtb
E11_LAN_ALIAS=ethernet1 OUT="$PWD/out/lan2" bash scripts/build-kernel.sh dtb
```

默认 ethernet0 保持不变。构建脚本只修改内核工作树内的 DTS 副本，并检查只有一个 Ethernet 别名且路径指向 fe010000。实测两份重编件均为 133454 字节，仅偏移 120725（从零计）的字符 0/1 不同。非法参数已拒绝。旧机原版与重编默认版二进制摘要不同，排序反编译对照无语义差异。

- ethernet0：`77eb70d04b62519268cd5284ef929ae31509a676abe2f70dc0bda09b6455ecd3`
- ethernet1：`08f8904e4dce9c664c1cfbf862fd0bafe16b729dd710288d45ae52d33baf06be`

旧机从原 USB 启动文件加载到 RAM 后，在 `fdt resize` 与 `booti` 间仅执行 `fdt rm /aliases ethernet0`、`fdt set /aliases ethernet1 /ethernet@fe010000`。两轮均确认网卡名 eth0、当前地址、永久地址及两项运行设备树 MAC 全部匹配 ID3 第二组，assign_type=0；WiFi 仍匹配 eFuse。首次在链路建立前采样，速率 -1，网关 1/2，日志确认第 21 秒完成激活。第二轮等待 nm-online 后 e11-eth0、千兆、DHCP 和网关 10/10 均通过。普通重启恢复第一组。

第三轮直接从 USB 根分区单独加载上述 ethernet1 重编件，未在线修改别名。确认 eth0 四项地址命中 ID3 第二组，e11-eth0 自动连接，1000 Mbps，网关 10/10，p3 零写入。重编 ethernet0 仅离线比对；实际恢复使用原 USB 自带的 DTB。未测试断电冷启动或备用 FIT。

**使用边界**：地址变化会导致 DHCP 租约、静态绑定和 SSH 入口改变。先核对本机第二组与网络冲突，准备可用的物理串口及原 DTB 备份；建议仅从串口一次性加载候选 DTB，不替换默认文件、不保存环境。该方案的恢复依赖下次启动继续加载原 DTB，永久覆盖后不会自动还原。不要将 DTB 当作引导镜像写入 eMMC。

## RC3：原厂 Android 的 GMAC1 取址路径

原厂整盘 GPT 与导出 boot、dtbo、uboot 双槽逐字节比对通过。Android boot v2 的 A/B 内核分别是 4.19.232+ 的 20251021 和 20260304 构建。每槽相对 0x5932600、0x5ea5800 两份 DTB，四份完全相同。`fdtget` 确认型号 Rockchip RK3566pro W-2356 Board，只有 ethernet1 指向 /ethernet@fe010000，状态 okay，rgmii，tx/rx_delay=0x28/0x21，未写固定 MAC。两份 DTBO 都只修改 chosen 和 reboot_mode。与通用引导器 FDT 不同。

原厂 ARM64 Image 两版分别核验，以下均为未压缩内核文件偏移，不是刷写地址：

1. 0x77edb8 附近以 ethernet 调用 of_alias_get_id，负值归零；0x7800dc–0x7800ec 将编号传到 GMAC 私有字段 +12，0x7800b8 注册取址回调。
2. rk_get_eth_addr（0x77fe00）先保留已有有效单播。否则检查索引 0/1，0x77fe84 起调用 rk_vendor_read(3, buffer, 12)，0x77fe94–0x77fecc 按 6 × 索引取六字节。索引 1 对应后六字节。失效路径可生成本地地址并尝试写回，Linux 工具不仿写。调用目标用内核导出表的相对地址核对。
3. 这是原厂驱动选择第二组的直接静态证据，不等于 Android 已启动后的抓包：引导器注入有效地址、用户态改址都可能影响最终值。当前 Ubuntu 已实测使用第一组。保持现有默认，第二组可按 RC2 临时验证。两个不同原厂样本的无线记录均相对第二组为 -20000/+20000；不能推断其他批次或实际无线芯片地址。

复核：`python3 -I tools/check_android_gmac.py E11_adb.img` 只检查已研究版本的 GPT 布局与内核、DTB、DTBO 指纹，不挂载分区，不读取设备身份、userdata 或执行固件。不适用于未知版本，不代表整盘完整性或可信启动验证。

## RC2：实机验证与系统修复

- 原厂备份四份 FIT 的引导器 FDT 均把 ethernet1 指向 fe010000，ethernet0 指向 fe2a0000；两者均 disabled，属于通用评估板配置，不能据此认定 Android 内核的最终选择。当前 Linux 的 ethernet0 指向 fe010000。
- `sudo e11-mac-audit --efuse`（独立版 `sudo python3 -I e11_mac_audit.py --efuse`）仅对 024c:a822 读取驱动 efuse_map。按 `include/hal_pg.h` 的 0x16A 从缓存与 HW eFuse Map 两段分别取 6 字节。旧机硬件、缓存、永久地址、当前地址一致，均不同于重建 ID2。此选项会短暂唤醒无线芯片，驱动在读取失败路径可能未恢复省电模式，不作为开机服务。不写 eFuse，不打印原始映射。保持 WiFi 硬件地址，不用推算值覆盖。
- LAN1 → LAN2 → LAN1 试验：切换前、试验中、恢复后三次均核对活动配置、实际 MAC、DHCP 默认路由和网关响应。租约分组 A → B → A，原 SSH 恢复，试验连接和定时器已清理；普通重启前后有线和无线地址逐字节不变。仅验证一次正常往返，不代表异常断电或后台服务被杀的回退也已验收。
- 发现构建 `cp -a` 保留构建用户 UID，旧机日志 `File owner (1001) is insecure`，实际依赖临时 Wired connection 1。改为不继承属主、逐项检查、显式设置 keyfile root:root 0600。旧机 USB 对照 overlay 精确修正 19 项属主，不递归处理系统目录，不修改数据初始化服务。新的 RootFS 构建仅安装诊断命令，不安装切换工具。不是整盘镜像。修复后第二次串口重启，正式 e11-eth0 自动接管，网关 2/2，千兆，原属主警告消失，系统 running，p3 零写入。独立临时目录中以 UID 1001、目录 0775 输入复测构建复制片段，输出 root:root、目录 0755、连接 0600、诊断 0755；未完整重构 RootFS。

### 临时 LAN2 试验（开发用）

仅限已确认第二组属于本机、网络中无冲突且有本地串口的 E11 USB 实验机。会中断 SSH、改变 DHCP 地址，可能在系统日志留下地址。仅限无特殊路由、认证、VLAN 或固定 IP 的简单 DHCP 环境，试验配置暂禁 IPv6。不检查其他主机是否已使用目标 MAC。请先检查同目录两个脚本来源，在 root 独占目录操作：

```bash
sudo install -d -m 700 /run/e11-lab-mac
sudo install -m 600 e11_mac_audit.py e11_lan_trial.py /run/e11-lab-mac/
sudo python3 -I /run/e11-lab-mac/e11_lan_trial.py
sudo systemd-run --unit=e11-lan-check --collect /usr/bin/python3 -I /run/e11-lab-mac/e11_lan_trial.py --trial-lan2
sudo journalctl -u e11-lan-check --no-pager
```

不带参数只预检。试验只建非持久、禁止自动连接的临时配置，先安排 100 秒后重新激活原 UUID 的独立定时器，正常路径立即恢复并取消。NetworkManager 或 DHCP 故障可能使恢复失败；串口用 `nmcli con show` 确认原 UUID 后 `sudo nmcli con up uuid 原UUID ifname eth0`。不要反复发起试验。无永久切换功能。

## RC1 原始观察（以下为硬件映射核验前的记录）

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
