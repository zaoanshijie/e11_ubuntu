# camera：GC2083 摄像头驱动（归档参考）

来源：旧 E11 项目 `firmware/camera57/`，在 fnOS 6.18.18 上跑通「GC2083 → CSI2 D-PHY → dw-mipi-csi2rx → rkcif (VICAP) → /dev/video0 → RGB24 → x264 → RTSP」。

| 文件 | 角色 |
|---|---|
| `e11gc.c` | GC2083 sensor 驱动（参考 OpenIPC/OpenGenic gc2083.c，ID 寄存器 `0x03f0/0x03f1` = `20/83`，I2C 地址 `0x37`） |
| `rkcif-*.c/.h` | Rockchip VICAP 采集控制器（Linux master 版本，注册 4 个 video 节点） |
| `dw-mipi-csi2rx.c` | DesignWare MIPI CSI-2 RX |
| `camclock.c` / `vipower.c` | 24 MHz 摄像头时钟（GRF 0x64）与电源使能（AVDD `GPIO3_D1`、PWDN `GPIO3_D0`） |
| `grab.h` | V4L2 buffer 辅助定义 |
| `bus.dtsi` / `vi.dtsi` / `peripherals.dtsi` | 旧三阶段 DTB 片段：I2C2 M1 pinctrl + cam clock；CSI/VICAP/IOMMU 节点；PDM 与 SPI 云台 |

**重要**：主线 6.18.70 已内置 `drivers/media/platform/rockchip/rkcif` 与 `drivers/media/platform/synopsys/dw-mipi-csi2rx.c`，旧 `.ko` 不应直接与主线驱动同时加载。接入步骤见 `docs/04-工程移植指南.md` §5.4：先核对主线 DT binding 与已注册 video 节点，再把 `e11gc.c` 改为主线 V4L2 subdev 接口并补 DT 节点。文件名 `e11gc.c` 在主线中应编译为 `e11gc.ko`（Makefile 已列出）。
