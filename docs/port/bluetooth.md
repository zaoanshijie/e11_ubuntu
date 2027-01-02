# RTL8822ES 蓝牙｜H5 与 BlueZ 发现通过

RC8 更新见[手机配对、断连和扬声器试播记录](../verification-20270101.md)。旧机低音量外放已听到，持续连接与自动路由仍未验收。

**依据**：[上游提案](https://lkml.iu.edu/2612.2/16155.html)、[构建](../../scripts/build-bt-lab.sh)、[UART1 覆盖层](../../dts/e11-bt-lab.dtso)。旧资料中的 Broadcom 路线不适用。UART2 是控制台，不能占用。

**排查**：UART1 115200 8E1 默认 TX40/RX0；GPIO2_PB7 拉高后五次 H5 同步成功。厂商寄存器 0x8822/0x000e 对应固件 project 33；独立标准查询曾超时。隔离编译 btrtl、hci_uart，加入 RTS/CTS 与 serdev，并临时提供 rtl_bt/rtl8822es_{fw,config}.bin。

**实测**：1f71798、24eb59d。单独加载时 RX=0；WiFi 就绪后重载蓝牙，固件 0x41d061c2，hci0 注册，两轮发现 4/5 条。不是配对测试。USB 试验 DTB 为 bd48b0f7…，非发布默认。

**后续**：同一冷启动条件做蓝牙先行、WiFi 先行、延迟重试对照，分离供电与时序因素。再验证配对、传输、共存和休眠；核许可前不打包固件。失败退回未叠加的 USB DTB。
