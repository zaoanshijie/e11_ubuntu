# TMI8150B 云台｜待开发

**依据与问题**：[归档 SPI 片段](../../drivers/camera/peripherals.dtsi)、[历史控制逻辑](../15-fnOS-legacy/repo/firmware/camera57/MotorController.kt) 仅用于核对协议和步数，不是当前内核已绑定的证据。

**进展**：旧机已断电接线，主线环境 SPI3 disabled；尚未发送运动指令。不得把摄像头采集成功视为云台驱动就绪。

**下一步**：先核引脚复用、片选、供电、限位和急停，在独立测试 DTB 开总线。有人现场观察且可立即断电时才测单轴小步、反向、停止；无位置反馈不做全程归零。默认不启服务。
