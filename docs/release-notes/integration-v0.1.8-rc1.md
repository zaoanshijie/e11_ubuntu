# E11 0.1.8 RC1｜驱动与启动集成源码预发布

**不是整机镜像，不提供已验证的刷机包。请勿据此覆盖新机 U-Boot、GPT 或 eMMC。**

合入 USB-A PHY 与启动盘修复、只读存储预检、驱动实验和验证脚本。默认 USB 优先；一次性 eMMC 标记未通过，未启用。蓝牙、摄像头覆盖层和开发 FIT 工具不进入默认启动链。

旧机 FIT 实际回读与测试基线一致；重建 FIT 的 U-Boot 程序仅编译时间变化，ATF 与引导 FDT 哈希相同。前级和整段引导区与重建包不同，新镜像未冷启验收。旧机屏损，仅确认 DSI 内核链路。下一步先在旧机验证同批 USB 镜像，再按清单测试新机。GStreamer 引用计数告警、无线冷启动、硬编和背光仍待验证。

- [总体流程与 22 份分册](https://github.com/zaoanshijie/e11_ubuntu/blob/integration-v0.1.8-rc1/docs/16-integration.md)
- [U-Boot 核验与摘要](https://github.com/zaoanshijie/e11_ubuntu/blob/integration-v0.1.8-rc1/docs/port/uboot.md)
- [新机屏幕首测和停止条件](https://github.com/zaoanshijie/e11_ubuntu/blob/integration-v0.1.8-rc1/docs/port/panel.md)
