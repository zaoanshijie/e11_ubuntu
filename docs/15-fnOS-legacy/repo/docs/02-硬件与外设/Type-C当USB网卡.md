# E11 Type-C 当 USB 网卡用（RNDIS）

> ⚠️ **2026-12-13 起，试验机已改用 Type-C 主机模式，本文做法在该机上已失效**
>
> Type-C 的 `dr_mode` 从 `peripheral` 改成了 `host`，用来接 U 盘/OTG 外设。
> 两种用法**互斥**，同一时间只能选一个：
>
> | 想要 | 做法 |
> |---|---|
> | Type-C 接 U 盘 / OTG 外设（当前） | `fdtfile=rockchip/rk3566-e11-usbc57.dtb`，见 [firmware/typec57/](../../firmware/typec57/) |
> | Type-C 当 USB 网卡（本文） | 需要 `dr_mode=peripheral`，用 `restore-io57.sh` 退回旧配置 |
>
> 本文保留作为**旧配置下的参考**，步骤本身仍然有效，只是需要先把 Type-C 退回从模式。

> 状态：**已跑通**，2026-12-05 00:12 验证
> 用途：Type-C 口连电脑，变成一块 USB 网卡，用来 SSH / SMB / 打开飞牛 Web

---

## 一、插上线就能用

用 Type-C 数据线把 E11 接到电脑（USB-A 转 C、C to C 都行），电脑会认出一块网卡：

```
Windows：USB RNDIS Adapter   → 设备管理器/网络适配器里能看到
Linux/macOS：usb0 / enp0s...
```

板子这边是 `usb0`，该网卡自带三个地址：

| 类型 | 地址 | 说明 |
|---|---|---|
| IPv4 | **169.254.42.1/16** | 免配置，电脑自动同网段（169.254.x.x） |
| IPv4 | **192.168.42.1/24** | 想在电脑侧配静态 IP 时用这个 |
| IPv6 | fe80::...（每个会话会变） | 临时可用 |

**不用改电脑任何设置**，直接能通：

```
ping 169.254.42.1
ssh admin@169.254.42.1
SMB \\169.254.42.1
浏览器 http://169.254.42.1:5666
```

实测：ping < 1 ms，SSH / SMB / 飞牛 Web 全部可达，链路速率 426 Mbps。

---

## 二、电脑侧怎么配静态 IP（可选）

默认走 169.254（APIPA）已经能用。如果觉得这个地址难记，给电脑那块网卡配个固定 IP：

```
IP      192.168.42.2
掩码    255.255.255.0
网关    留空
```

或者一条命令（管理员 PowerShell）：

```powershell
New-NetIPAddress -InterfaceAlias "以太网 3" -IPAddress 192.168.42.2 -PrefixLength 24
```

---

## 三、Windows 驱动

第一次插上会看到一个 `RNDIS` 设备带黄色感叹号（Code 28）。装一次内置驱动即可，之后永远不用再管：

```
设备管理器 → 网络适配器 → RNDIS（黄色感叹号）
右键 → 更新驱动程序 → 浏览我的电脑上的驱动程序
→ 让我从计算机上的可用驱动程序列表中选取
→ 网络适配器 → 厂商 Microsoft → 型号 「USB RNDIS 适配器」
→ 下一步 → 完成
```

装完显示 `USB RNDIS Adapter`，状态 Up 就对了。

---

## 四、开机自启（已配置）

gadget 的 configfs 配置是内存态的，重启就没了，所以做成了 systemd 服务：

```
/usr/local/sbin/usb-gadget-setup.sh       ← 建 gadget、绑 UDC、给 usb0 配 IP
/etc/systemd/system/usb-gadget.service    ← 开机调用，已 enable
```

检查/操作：

```bash
systemctl status usb-gadget.service     # 看状态
systemctl restart usb-gadget.service    # 重建 gadget
journalctl -u usb-gadget.service -n 20  # 看日志
```

> 注意：服务是 `oneshot` + `RemainAfterExit`，如果手动删了 `/sys/kernel/config/usb_gadget/g1`，
> 需要先 `systemctl stop usb-gadget` 再 start 才会重新建。

---

## 五、底层是怎么做的（DTB 改动）

飞牛原版 DTB 里 Type-C 那条链路是错的，一共改了 6 处，都在 `/usb@fcc00000` 和它的 PHY 上：

| 项 | 改动 | 为什么 |
|---|---|---|
| `status` | disabled → **okay** | 原版控制器根本没启用 |
| `dr_mode` | otg → **peripheral** | 固定当设备，不做角色切换，避免依赖 extcon |
| `quirk-skip-phy-init` | **加上** | 原厂就有；不加时 PHY 初始化会卡死整个内核 |
| `reset-names` | 加 `"usb3-otg"` | 原厂有，飞牛缺，驱动按名字找 reset 会失败 |
| `extcon` | **删掉** | 原指向 `usb2phy@fe8a0000`，那不是 extcon 设备 |
| `otg-port` 的 `phy-supply` | **删掉** | 原厂没有；它是 `gpio0.22`，而该脚和 PWM7 抢引脚 |

**关键：全程没有碰 `gpio4.21`。** 之前两次把系统搞死都是在启动阶段拉这个 GPIO，因为在没有 husb311 驱动接管的情况下，它会让电源进入异常状态。device 模式不需要板子输出 VBUS（电脑反过来供电），所以这个雷被完全绕开了。

---

## 六、局限

| 能力 | 状态 |
|---|---|
| 电脑 ↔ E11 数据传输（SSH/SMB/Web） | ✅ 可用 |
| 速率 | 426 Mbps（RNDIS 协商值，受 USB 2.0 / CPU 限制） |
| Type-C 接 U 盘/硬盘（host 模式） | ❌ 需要 VBUS 输出 → 需要 husb311 接管 |
| Type-C 给手机充电 | ❌ 同上 |
| Type-C 同时做 host + device 自动切换 | ⚠️ 驱动已就位，但没接角色切换，没启用 |

要接 U 盘，用蓝色 USB-A 口（支持 USB 3.0，已完全可用），或者接个 USB Hub 扩口，比修 Type-C 实在。

---

## 六点五、husb311 驱动接入记录（2026-12-05 凌晨）

### 结论

**probe 成功了，但只做到「看得见」，没让它「管得着」。**

```
rt1711h 0-004e: supply vbus not found, using dummy regulator    ← 没报错
/sys/class/typec/  port0  port0-partner
```

读到的实时状态：

```
data_role      = host [device]
power_role     = source [sink]
port0-partner  = port_type=[dual] source sink
power_operation_mode = 3.0A
orientation    = reverse
usb_typec_revision = 1.2
```

### 怎么做到的（关键：不用编译）

内核自带 `tcpci_rt1711h.ko`，而 **HUSB311 与 RT1711H 寄存器兼容、pin 兼容**（Hynetek 官方文档 + 上游 LWN 补丁都这么说）。所以 DTB 里把 compatible 写成 `richtek,rt1711h` 就能命中现有驱动。

```bash
# 1. 开启 i2c0（飞牛原版是 disabled，且没有任何子节点）
sudo fdtput -t s rk3566-box-demo.dtb /i2c@fdd40000 status okay

# 2. 建 husb311 节点（compatible 用 rt1711h）
sudo fdtput -c rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e
sudo fdtput -t s rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e compatible richtek,rt1711h
sudo fdtput -t x rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e reg 0x4e
sudo fdtput -t x rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e interrupt-parent 0x5a   # gpio0
sudo fdtput -t x rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e interrupts 0x15 0x08    # pin21, LEVEL_LOW

# 3. connector 子节点（缺一个属性就 -22）
sudo fdtput -c rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e/connector
sudo fdtput -t s rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e/connector label USB-C
sudo fdtput -t s rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e/connector data-role dual
sudo fdtput -t s rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e/connector power-role dual
sudo fdtput -t s rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e/connector try-power-role sink
sudo fdtput -t x rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e/connector op-sink-microwatt 0xF4240
sudo fdtput -t x rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e/connector sink-pdos 0x0401912c
sudo fdtput -t x rk3566-box-demo.dtb /i2c@fdd40000/husb311@4e/connector source-pdos 0x0401912c
```

### 踩坑记录

| 症状 | 原因 | 修法 |
|---|---|---|
| `Can't find connector node` then `-22` | 缺 connector 子节点 | 加 connector |
| 加了 connector 还 `-22` | 缺 `sink-pdos` / `source-pdos` / `op-sink-microwatt` | 补上三个属性，值照原厂 DTB |
| connector 里写 `compatible = "usb-c-connector"` | 原厂没这个属性，会让内核把它当独立 typec 设备 | **删掉** |

PDO 编码参考：`0x0401912c` = PD 固定 5V/1A + USB 通信能力。

### 为什么停在「看得见」

要让它控制 VBUS 输出，必须接 `vbus-supply = <&regulator-vcc5v0-usb2-otg>`，那就回到 `gpio4.21` —— **今晚已经让系统挂过三次的那个引脚**。

虽然由 tcpm 接管理论上比手动拉高安全（它根据 CC 状态决定时序），但没人能保证不会在某个时序上再死一次。收益（Type-C 能接 U 盘）远小于风险，所以到此为止。

---

## 六点六、Windows RNDIS 驱动掉绑定的问题（待修）

重启后 Windows 那边会变回 Code 28：

```
USB Composite Device  E11FNOS01     OK      ← 设备本身在
RNDIS                 Code 28       Error   ← 驱动绑定丢了
```

手动从列表选驱动的做法不持久。**推荐改 VID/PID 成 Linux gadget 通用值**：

```
idVendor  0x1d6b → 0x0525
idProduct 0x0104 → 0xa4a2
```

Windows 自带驱动会直接认成 `Linux Ethernet/RNDIS Gadget`，不用手动装，重启不掉。
改的地方是 `/usr/local/sbin/usb-gadget-setup.sh` 里两行 `echo`。

---

## 七、如果哪天要换成 U 盘模式（mass storage）

内核已经带了 `CONFIG_USB_CONFIGFS_MASS_STORAGE=y`，改起来只是换 function：

```bash
systemctl stop usb-gadget
# 进 configfs 删掉 rndis 软链，改成 mass_storage.0
# echo /dev/mmcblk0p2 > functions/mass_storage.0/lun.0/file
```

插电脑就是一块 U 盘，Windows 零驱动。把某个目录的文件暴露出去，比网卡更直观。

---

## 八、出问题怎么办

| 症状 | 处理 |
|---|---|
| 电脑看不到设备 | 拔插一次；确认 Type-C 线是**数据线**不是纯充电线 |
| 网卡有了但 ping 不通 | 板子上 `ip -br a show usb0` 看有没有 169.254.42.1 |
| usb0 不存在 | `systemctl restart usb-gadget`，或看 `/sys/class/udc/` 里有没有 `fcc00000.usb` |
| 整个系统起不来 | 刷回 `boot_part_e11p3.img`（Type-C 改动前）或 `e11p4.img` |
