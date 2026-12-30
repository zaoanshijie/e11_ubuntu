# GC2083｜1080p RAW10

**依据与问题**：[驱动](../../drivers/camera/e11gc.c)、[旧项目寄存器表](../15-fnOS-legacy/repo/firmware/camera57/regs.h)、[参考仓库](https://github.com/yuanyiHY/AIUniBOX-E11-fnos/tree/5cff9a94)。旧版板型及 GPIO 固定，I²C2 默认 M0 不通，独立构建缺 regs.h。改为 DT 取资源，M1、0x37、24 MHz、GPIO3_D1 AVDD、D0 低有效 PWDN，读 0x03f0/1 得 20/83。

**复现**：8c5544b，KDIR 指向完成构建的 6.18.70，GC_REGS 指向 LF 版上述表；运行 `bash scripts/build-camera-lab.sh`。表 SHA256 `01ce4a2e6f7ddab8feb524d9ba0b50009e864d2c831da9c6092feea85494153f`。仅在旧机测试盘按[采集链](csi.md)加载；`bash scripts/test-camera-lab.sh` 不存画面。

**实测**：45 帧首采；修复 PM 后 15+15+15+300 帧长度、范围和非恒定抽样通过，另测 300 帧约 30.01 fps。管道检测 20 秒曾在第 256 帧超时，改 60 秒；不能把校验速度当传感器帧率。

**待办**：目前单实例、固定模式，不代表 ISP 生效。先校准 Bayer 和曝光，再验多轮启停、断流恢复及长稳。未经许可不存现场画面。见[软件视频](rgb.md)。
