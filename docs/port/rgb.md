# RAW10 转色与软件 H.264｜非硬编

**问题与参考**：RG10 不能直接当 RGB。沿用 [grab.h](../../drivers/camera/grab.h) 偶数序号取帧，[rgb-lab.c](../../drivers/camera/rgb-lab.c) 每个 RGGB 单元取红蓝、两绿平均，线性缩至 8 位，非 ISP 或完整插值。

**过程与证据**：db42233。先做合成像素自检，再按[脚本](../../scripts/test-camera-h264.sh)将 960×540 RGB24 经 YUV420P、libx264 和 FFmpeg 管道解码。普通用户 75/75 帧，采集输出 6.232 秒约 12.03 fps，未落盘、未开 RTSP。

**待办**：15 fps 是声明速率。需拆分采集/拷贝/编码耗时，验证 Bayer、黑电平、白平衡后再比较 RGA；摄像头与网络服务默认关闭。硬编另见 [RKVENC](rkvenc.md)。
