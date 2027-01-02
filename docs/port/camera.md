# GC2083｜1080p RAW10

## 与 SPI3 联合验证

在旧机 USB 测试系统单次加载 [联合设备树](../../scripts/build-camera-dtb-lab.sh)。手动加载修正的 CSI PHY 和 e11gc 后读到 ID 2083。本次媒体图为 media0，id0 对应 video0，不能写死视频节点。先运行 `bash scripts/test-camera-lab.sh`，四轮共 345 帧抽样通过。加载 e11_pan 并确认使能低后运行 `bash scripts/test-camera-sequence.sh`，三轮 30、30、900 帧分别为 30.01 fps，最大帧间隔 33.33、33.33、33.35 ms。每轮内部序号连续，缓冲区均为 4147200 字节。停流两秒后 e11-camera-test 和 fdfb0000.csi 均为 suspended，SPI 消息数仍为零。

第二个脚本解析 Ubuntu 24.04 的 v4l2-ctl --verbose 元数据，要求先配置 RG10。两项测试均未保存或传输现场画面。尚未测试电机运动对采集的影响。

**依据与问题**：[驱动](../../drivers/camera/e11gc.c)、[旧项目寄存器表](../15-fnOS-legacy/repo/firmware/camera57/regs.h)、[参考仓库](https://github.com/yuanyiHY/AIUniBOX-E11-fnos/tree/5cff9a94)。旧版板型及 GPIO 固定，I²C2 默认 M0 不通，独立构建缺 regs.h。改为 DT 取资源，M1、0x37、24 MHz、GPIO3_D1 AVDD、D0 低有效 PWDN，读 0x03f0/1 得 20/83。

**复现**：8c5544b，KDIR 指向完成构建的 6.18.70，GC_REGS 指向 LF 版上述表；运行 `bash scripts/build-camera-lab.sh`。表 SHA256 `01ce4a2e6f7ddab8feb524d9ba0b50009e864d2c831da9c6092feea85494153f`。仅在旧机测试盘按[采集链](csi.md)加载；`bash scripts/test-camera-lab.sh` 不存画面。

**实测**：45 帧首采；修复 PM 后 15+15+15+300 帧长度、范围和非恒定抽样通过，另测 300 帧约 30.01 fps。管道检测 20 秒曾在第 256 帧超时，改 60 秒；不能把校验速度当传感器帧率。

**待办**：目前单实例、固定模式，不代表 ISP 生效。先校准 Bayer 和曝光，再验多轮启停、断流恢复及长稳。未经许可不存现场画面。见[软件视频](rgb.md)。
