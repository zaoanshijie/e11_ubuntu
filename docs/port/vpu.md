# Hantro VPU｜H.264 无状态硬解

**卡点**：fdea0000.video-codec 暴露 S264 切片而非普通有状态接口。6.18.70 drivers/media/platform/verisilicon 的 `hantro_h264_mv_size` 说明缓冲区还有运动矢量空间；直接对比整块会失败。

**复现**：9bf9434，FFmpeg/libx264 生成 Baseline；临时解包 GStreamer 1.24.2、coreelements、videoparsersbad、v4l2codecs 和 Orc。`gst-inspect-1.0 v4l2slh264dec` 成功后运行 [test-vpu-lab.py](../../scripts/test-vpu-lab.py)。按对齐尺寸仅比较 NV12 有效区，允许已知附加长度 w×h/4+32。

**证据**：320×240/30 帧、1280×720/12 帧、1920×1088/6 帧，软硬逐字节一致，中断共 +48，结束 suspended。

**遗留**：前两组出现 gst_mini_object_unref CRITICAL；复测不同插件版本、EOS 释放和长循环，另验 1080 裁剪、B 帧和错误恢复。未验证 H.265 或实时吞吐，依赖未固化。
