# E11 USB 启动与网络复核 · 2027-01-01

按 RC7 文档核对已装系统。板上 Ubuntu 24.04.5、Linux 6.18.70。没有重刷设备。设备身份、引导区回读及原始串口日志只在本地保留。

## 已复测

- 从 eMMC LBA 64 起只读提取 33,521,664 字节。前 2,621,440 字节及绝对 LBA 0x4000 起 4 MiB 分别匹配 tools/e11_merge.py 的 FRONT、REAR。不要用旧版单 FIT 长度判断 RC6。
- 正常热重启 1 次。SPL 先探测 MMC2 超时，随后 MMC1 读取 0x4000，主 FIT 九项 SHA256 均 OK。U-Boot 2017.09 从 usb 0:1 找到 boot.scr，Linux 根分区 /dev/sda2。日志仍有厂商 DTB 探测失败及 FDT_ERR_BADOFFSET，不能宣称无告警。系统 running，失败单元 0，p3 写入计数重启前后均为 0。
- Linux mmc0 为 8 位 HS200、1.8 V、实际 200 MHz。引导区三次 O_DIRECT 回读均与重启前一致，err_stats 全零。启动有三条 52 MHz 告警，全部在卡枚举完成之前。6.18.70 的 drivers/mmc/host/sdhci-of-dwcmshc.c 先调用 clk_set_rate 和 sdhci_set_clock，在 HS200/400 收到不高于 52 MHz 的非零时钟请求时告警并跳到 enable_clk，跳过低速 DLL 配置。不能从该告警推断时钟设置失败。core/mmc.c 切换 HS200 时序后设置 hs_max_dtr，之后才调用 mmc_set_bus_speed。sdhci.c 在时钟变化和重新使能 SD 时钟时均可能调用 set_clock。现象符合初始化过渡，三次调用尚无逐次动态跟踪。保留告警与 DTB。
- ethernet0 指向 fe010000，Linux eth0 千兆全双工，DHCP 和默认路由正常。重启前 1472 字节禁止分片 ping 30/30，网关 3/3。重启后地址不变，ping 3/3，SSH 握手的 ED25519 指纹与串口读取一致。未验证 U-Boot 网络传输或持续满载。
- 热启动后 wlan0 绑定 rtl88x2es，扫描到 2.4 GHz 32 条、5 GHz 25 条，默认路由仍为有线。AIC 模块因通配 sdio:c07v*d* 也被加载，未占用 024C:A822。
- 在构建机复制干净的 73e2a48b7632eeb9a78195d328e1fae39d9fc8ef/rtl8822cs，执行 drivers/wifi/prepare-618.py 后通过内核树外模块构建。存在编译警告。GPL，alias 为 sdio:c07v024CdA822*，vermagic 为 6.18.70 SMP preempt mod_unload aarch64。srcversion 与运行模块均为 07E7E4AE5C6D236AC7A6702，文件 SHA256 和 Build ID 不同。

## 冷启动与有线复测

跨午夜连续三轮，均在串口 Power down 后人工重新上电。每轮都从主 FIT 启动，九项校验通过，USB 根 /dev/sda2，系统 running，wlan0 出现，eth0 千兆全双工。三轮 DHCP 地址与 SSH 主机指纹相同，每轮网关 3/3。每轮引导区直接读取与基线一致，p3 零写入，HS200 200 MHz，错误统计均为 0。每轮重现三条时钟告警。日志分别为 cold1.log 至 cold3.log 及 check1 至 check3。

第三轮后在构建机和 E11 间用单 TCP 连接顺序双向传输，各 256 MiB，逐块比对。E11 接收 940.78 Mbps，发送 940.88 Mbps。网卡 RX/TX 错误及丢弃计数前后均为零。仅为局域网短测。

## 选配无线驱动 · 1 月 2 日

四轮启动均核对 OP-TEE 校验及看门狗 armed → 扫描 usb 0:1 → disarmed。第三轮冷启动后复核旧机身份和引导区，在 /run 临时加载独立编译的模块，核对运行 Build ID 为 6ea6539ef09afa033129f95d4e21b02816f62f76。两次主动扫描分别得到 2.4/5 GHz 记录 22/26、29/27。eth0 默认路由未变，carrier_changes 保持 1。已通过 modprobe 恢复原模块，核对原 Build ID，清除临时副本。系统 running，整块 eMMC 和 p3 写入均为零。此项不覆盖后续打包的完整镜像。

## 1 月 2 日 USB 候选镜像

构建基线为 dfcde4b 加本次未提交的脚本修改。Linux 构建使用已有 6.18.70 编译树的独立副本增量完成 full，内核包含 1438 个模块。选配 88x2es 的 Build ID 为 598ae25676d4ede64cbf8a3c811993dee5015c82。没有启用实验蓝牙。

构建主机重启后重新解压 Ubuntu Base 并复用软件包缓存。补装 libc6-dev-arm64-cross 后从 RKNN 阶段续跑。修复清理挂载时全局关闭 errexit 的问题，新增编译前头文件检查。镜像脚本完整跑通，12 项摘要核对通过。旧镜像在缺少无线模块处被离线检查拒绝，新镜像通过 GPT、ext4、内核、DTB、uInitrd、boot.scr、根分区、数据隔离、SDIO 别名和依赖检查。

### 独立介质与回切

压缩镜像 533403693 字节，SHA256 为 `bffeb2d1509d455f3243d2292e80dcd3c12497405e9b70a09eb1b8e915d7093d`。Innostor 59.5 GiB 备用盘回读前 11205083136 字节与原始镜像逐字节相同。保持原始镜像布局，备用 GPT 位于镜像末尾，Linux 报告并非介质末尾。未调整分区或扩容。原 F302 单独保留。

|轮次|根分区|2.4/5 GHz 扫描条数|核验结果|
|---|---|---|---|
|首次冷启|sda2|63/34|主 FIT、看门狗交接、自动加载、满 MTU ping 30/30|
|一次性 eMMC|mmcblk0p2|未测|启动请求已消费，USB 无挂载、无交换，data.mount 与数据初始化均为 masked-runtime|
|普通重启回 USB|sda2|58/26|预检再次通过，模块 SHA256 及 Build ID 与镜像相符|
|第二次冷启|sda2|46/31|主 FIT 9 项校验通过，网关 5/5|
|第三次冷启|sda2|53/33|主 FIT 9 项校验通过，网关 5/5，零失败单元|

各轮系统 running、千兆网络、p3 零写入。USB 与 eMMC 系统 SSH 主机密钥不同，切换后通过物理串口核验。USB 镜像本身未预装切换工具，首次启动后仅为本测试盘安装与 Linux06 匹配的 RC6 套件 once 组件及本机绑定，未使用 tools/dev 中面向旧 FIT 的脚本。实际切换前复核了 eMMC 启动文件、屏蔽参数、根分区、串口和身份。没有从 eMMC 再次写盘。未来从 eMMC 暂存压缩包需核对剩余空间和完整摘要，写入只允许已核验且未挂载的测试盘。重写后需重新检查工具与绑定。

### NPU 频率统计单独验证

三次新盘冷启动都出现一次 `Couldn't update frequency transition information`。驱动先把 SCMI 的 594 MHz 映射到 600 MHz OPP，devfreq 核心按 initial_freq 初始化 previous_freq。注册后驱动又用硬件读数 594 MHz 覆盖它，导致在 OPP 表内精确查找前一档失败，首次变频未计入 trans_stat。

保留注册前选定的 OPP，移除注册后两处覆盖。未更改 OPP、电压或硬件时钟配置。在测试 USB 根的 updates 目录安装单独编译的 rknpu.ko，保留 extra 中原件，depmod 后正常热重启。运行模块 srcversion 为 E5F799FCAF1FB8C89B510D2。修复后一次热启动未出现该告警，trans_stat 记录 600 → 200 MHz。短暂将最低频率调至 400 MHz 再恢复 200 MHz，实测时钟 396 → 198 MHz，累计三次变频，系统 running，p3 写入仍为零。此次检查不涉及模型推理。

上面的压缩包及冷启动记录不含这次 NPU 更新。要回到原模块，仅在确认 updates 中的文件为本轮测试件后将它移出模块目录，重新运行 depmod 并重启。

### 5 GHz 入网与同网段双接口测试

使用指定的 WPA2 接入点，5180 MHz，80 MHz 信道。口令仅经交互式密码提示交给测试盘上的 NetworkManager，不进入构建输入。无线 DHCP 正常，配置自动连接，IPv4 不接管默认路由与 DNS，测试连接禁用 IPv6。有线默认路由 metric 100，无线直连路由 metric 650。

构建机与设备在同一局域网。iperf3 3.16 单 TCP 流，分别测试 12 秒，用 `--bind-dev wlan0` 和 `-B` 指定无线源地址，并核对两个网卡的字节增量。接收端口径上行 137 Mbps、下行 153 Mbps。上行发送端重传 0 次，下行发送端 6 次。无线 1472 字节 ICMP 负载禁止分片，50/50 返回，平均 2.266 ms。驱动 RX 丢弃计数有增长，不能据此宣称长时间零丢包。连续三次手动断开并激活连接均恢复 DHCP 和无线 ping，有线载波未中断。

一次正常热重启后，无需再输入口令，wlan0 自动恢复 5 GHz 连接及原 DHCP 地址，绑定 wlan0 的 ping 8/8，有线 ping 3/3，默认路由仍为 eth0。系统 running，失败单元 0，p3 零写入。无线配置文件属主 root、权限 0600，仅保留在测试盘。公开镜像不包含现场连接配置。

## 1 月 2 日补测 · 蓝牙配对与 A2DP 回连

使用本次 USB 镜像对应的 6.18.70 构建树副本运行 `scripts/build-bt-local.sh`。旧版实验内核的 DMA heaps 和 TEE 配置不同，未复用。私有补充包八项摘要核验通过。在测试盘备份模块索引，将 btrtl、hci_uart 放入 updates，安装两份私有固件并运行 depmod。串口单次加载测试 Image 和 DTB，保留默认启动文件。UART1 PIO、H5 和 hci0 自动初始化成功，固件版本 0x0352d597。

BlueZ 扫描找到指定 Android 手机，双方确认后 Paired 和 Bonded 均为 yes。未设为 Trusted。首次主动连接报 br-connection-profile-unavailable，日志显示 A2DP 服务不可用。测试盘原有 PipeWire，补装 wireplumber、libspa-0.2-bluetooth 和 dbus-user-session。缺用户会话总线时 WirePlumber 退出码为 70。

本次仅在无桌面的测试用户下启动用户服务。WirePlumber 0.4.17 的用户配置文件 `~/.config/wireplumber/bluetooth.lua.d/80-e11-bt7.lua` 内容如下，必须早于 90-enable-all.lua 加载。仅用于单用户实验环境。

```lua
bluez_monitor.properties["with-logind"] = false
bluez_monitor.properties["bluez5.roles"] = "[ a2dp_sink ]"
```

重启用户的 WirePlumber 后，控制器公布 Audio Sink。手机已断开时主动执行 bluetoothctl connect，返回 Connection successful，出现 MediaTransport 和播放器，wpctl 识别到 bluez5 设备。连接前后核对 Connected 均为 yes，期间 wlan0 到构建机 ICMP 20/20，平均 1.689 ms。系统 running，p3 无写入。

测试时播放器暂停，/dev/snd 只有 timer。尚未验证媒体流解码、扬声器出声、重启后自动回连或长时间共存。测试盘保留组件，普通重启将恢复默认内核和设备树。未更新公开镜像。

### 回连后断流复测

手机端反馈断开时，BlueZ 仍可显示 Connected，播放器和 MediaTransport 甚至停留在 playing / active。切换到 SBC 并重连后曾出现 44.1 kHz 双声道 S16LE 输入节点，但随后 ACL 接收计数停止增长，虚拟输出多次 5 秒采样峰值为零，读取 RSSI 报 I/O 错误。上面的 Connection successful 只能证明瞬时回连，不能作为持续连接或音频验收依据。

将 serial0-0 的 power/control 临时设为 on 后仍复现。保持唤醒时每秒一次读取 RSSI，空闲状态连续 100 次成功，停止查询后一段时间再次失败。原因仍待定位，尚不应将轮询做成默认服务。可发现性另测，原先 Discoverable 为 no，临时打开 300 秒后控制器显示 PSCAN ISCAN，未开放新配对。需对端复核。

### 续测 · 手机 A2DP 到板载扬声器

保持串口子设备唤醒、SBC 接收和限时 RSSI 轮询，手机恢复播放后，播放器 playing、传输 active，PipeWire 输入 S16LE 双声道 44.1 kHz。一次 5 秒窗口内 RX 从 2281444 增至 2518164 字节，ACL 从 3902 增至 4264。虚拟输出 48 kHz 双声道样本峰值非零。此次组合下可持续收音，尚未隔离各项设置的影响。

使用同一内核构建树执行 `AUDIO_ONLY=1 KDIR=/path/to/kernel bash scripts/build-lab-drivers.sh`。核对摘要后临时加载 acm8623.ko。为避免自动切换输出，加载前临时限制新声卡设备节点为 root 访问，试验后撤下临时规则。使用测试用户读取 PipeWire 的 auto_null 监视输出，实时通过管道送给 ALSA，未保存音频。两级软件音量均为 1.00，功放左右均为 128（−40 dB）。

10 秒限时试播使用 hw:rockchipi2s1sou,0、48 kHz、S16_LE 双声道。PCM RUNNING，寄存器 0x16 从 02 到 03 再回 02，0x17/18/19 始终 00/04/00。现场确认能听到手机播放内容，音量较小。限时结束后 PCM closed。FAULT2 的 04 仍需查明。尚未实现默认路由、开机加载或无轮询稳定回连。

## 下一轮

保留测试 U 盘和串口。待测 2.4 GHz、接入点中断后的恢复、长时间传输与蓝牙共存。优先打通其余硬件，NPU 后续测试暂缓。合并镜像仍需单独复测。

## USB 3、相机与人工云台标定

1. Innostor 直插蓝口，在引导及 Linux 均为 480 Mbps，RAM DTB 单独尝试五项 DWC3 兼容设置后仍为 480。安全关机，现场换回 F302，核对实际协商速率和只读分区摘要。运行 test-usb-boot-lab.sh，记录[三轮数据及 PM 对照](port/usb.md)。未将五项兼容设置加入默认树。
2. 从同一内核树独立编译并单次载入联合 DTB，核对 I²C 地址、供电及 ID。按[采集记录](port/camera.md)先运行 test-camera-lab.sh，再运行 test-camera-sequence.sh，检查帧号、载荷和停流挂起，不保存图像。
3. 现场重新接线后对照 fnOS 程序与内核驱动。先做静止基线，再用六带光学检测单次点动。早期小位移现场未辨认，扩大行程后现场确认双向转动。故障锁定、普通模式行程和实验细节见[云台原始记录](port/ptz.md)。
4. 改用人工标定面板，现场人员操作。第一轮右端被程序 64 格上限截断，记录作废。扩展上限，增加清除、归档和模拟测试。手动转动后重新标定 L=-10、R=61，跨度 71 格，每格 4 指令单位。按 180° 估算每格约 2.535°，左右各留一格。仅作旧机比例记录。详见[操作手册](port/ptz-calibration.md)。
5. 离线模拟 72 个起点与 70 个内部目标，检查同一中点、限位、反向、漂移、超时、取消和清除。没有自动回中或尝试撞挡。重刷后旧面板的主机、盘和模块校验必须重新核实。
