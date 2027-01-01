# E11 Ubuntu 网络 RC6：板载蓝牙自动加载与 UART1 PIO

实验预发布，仅源码和复现记录。不是 U-Boot RC6，也不是可刷写的 Ubuntu 整盘镜像。无原厂固件、无设备身份、无 U-Boot 变更。默认构建不开启蓝牙实验。

## 旧机实测

- 6.18.70 的 UART1 定义了 dmac0 请求 2、3，未指定 dma-names。补 tx/rx 后 debugfs 确认 dma0chan2/3 分别绑定 tx/rx，警告消失，但 H5 无法握手，TX 4456、RX 0。强制串口子设备保持 active 仍失败。没有将这版 DTB 纳入发布。尚未定位 DMA 接收失败的底层原因，不能据此解释所有历史故障。
- 改用中断收发（PIO）。补丁仅在 E11、0xfe650000、已启用的 RTL8822ES 蓝牙子节点同时匹配时跳过 DMA。没有关闭系统 DMA，也没有隐藏全局告警。沿用 RC5 含 GPIO2_C1 的设备树。日志出现 E11 UART1: using PIO for Bluetooth H5，UART1 未占用 DMA，I2S 仍有 DMA。
- 在已有 USB 系统备份模块索引后，临时放入 updates 下的 btrtl 和 hci_uart、标准固件目录下的两份文件，执行 depmod。由 serdev modalias 自动加载，无启动延时脚本、无手动 insmod。三轮经串口一次性选择测试 Image/DTB 的热启动均自动识别 hci0，启动后约 15–16 秒报告固件 0x0352d597，地址对照一致。第三轮使用本脚本重编的模块，TX 90815 / RX 10213。内核 SHA256 ed188a2387b2ce825a78ea4cd61533278e83979f81c2c61a55fdc77611257a07，DTB 39a672419063f84dc2bcc44b7b3b5fd1bcb400ce1d0298554dea7063428cd507。
- 运行时串口电源状态从 suspended 转为 active 后能发现 LE 对端。直接 iw 扫描两次忙，改用 NetworkManager 强制重扫与 BLE 发现并行，分别得到 56 个 BSS / 3 个 LE 对端、46 个 BSS / 6 个 LE 对端。这不等于整机休眠恢复或并发传输测试。
- 已撤回临时模块及固件、逐项还原索引；原 USB 启动文件未替换，普通重启回到默认系统，running，引导区摘要未变，p3 零写。

## 本地私有构建

使用该标签完整源码，Linux 环境、LF 换行，先完成标准 6.18.70 内核及 RootFS 构建。使用同一构建的专用内核树副本（脚本会修改该副本）。不要在日常共享源码树中执行。使用单独的私有 OUT，包含标准内核包、rk3566-e11.dtb 和 RootFS 包，禁止同步到公开产物目录。

```bash
export KERNEL_SRC=/path/to/dedicated-built-kernel
export OUT=/path/to/private-out
export E11_BT_VENDOR=/path/to/extracted/vendor/firmware
export E11_BT_LOCAL=/path/to/new-private-supplement
bash scripts/build-bt-local.sh
```

原厂文件要求见 docs/system-mac-rc5.md。补充目录必须不存在，且在 OUT 外。已验证 8 项摘要、匹配样本通过、错内核配置和不同有线别名的基线 DTB 被拒绝。清单用于一致性校验，不是可信签名，只使用本人构建的目录。

新增 scripts/build-image.sh 的 E11_BT_LOCAL 选项，在镜像暂存目录合并内核、DTB、updates 模块和固件；CI 拒绝该选项。该入口仅做语法检查和组件校验，尚未走完整镜像构建及试刷流程。启用后镜像含原厂文件，不可公开分发。既有整盘构建含 GPT 和数据分区初始化逻辑，不用于保留 p3 的安装场景。仅验证已有旧机 USB 系统，不用于新机。冷启动、配对、音频、整机休眠和长期压力待测。
