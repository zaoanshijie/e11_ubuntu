# DesignWare MIPI CSI-2 RX｜双 lane

**问题与资料**：6.18.70 的 drivers/media/platform/synopsys/dw-mipi-csi2rx.c 可用，但原设备树链路不完整，默认 pad 格式为 3840×2160，与 GC2083 不同。参见[覆盖层](../../dts/e11-camera-lab.dtso)。

**处理**：fdfb0000 接收器以 rk3568-mipi-csi2 匹配，输入 data-lanes 1/2，输出连 VICAP。先处理 [PHY 延迟探测](csi.md)，再将接收端 sink 与 rkcif sink 同设 SRGGB10_1X10/1920x1080，确认双向 remote-endpoint 和 ENABLED 链路。

**结果与待办**：旧机 id0 采集成功；不代表多 VC、高分辨率已测。下轮检查 CSI 错误和冷启动枚举，失败先区分 PHY 未绑定、格式不匹配和传感器无数据。
