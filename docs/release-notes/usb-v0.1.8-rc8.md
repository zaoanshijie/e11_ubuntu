# E11 Ubuntu 24.04.5 · 0.1.8 RC8

**完整 USB 验证版，Linux 6.18.70 arm64。先在旧机重刷 U 盘，再准备新机显示测试。** [操作手册](https://github.com/zaoanshijie/e11_ubuntu/blob/usb-v0.1.8-rc8/docs/E11-RC8.md) · [实测范围](https://github.com/zaoanshijie/e11_ubuntu/blob/usb-v0.1.8-rc8/docs/STATUS.md)

- Windows 下载 e11-ubuntu-usb.img.zst、同名 .sha256 和 e11-usb-flasher-0.1.8-rc8.zip。核对摘要、解压工具、运行 flash-usb.cmd 并回读。写入会清空所选 U 盘。不要写入 eMMC。初始 e11 / e11，隔离网络首次登录后立即改密，串口核对新 SSH 指纹。
- 已有可用 USB 引导的设备无需更换引导。附原版 RC6 分段工具，仅与同机备份配合。新机需先确认可恢复和引导兼容性。
- 含千兆网、RTL8822ES Wi-Fi、PHY 电源管理及频率统计修正。/opt/e11/lab 备有面板、背光、音频、相机、云台、蓝牙实验模块及可选 DTB。无原厂蓝牙固件、现场配置或 RKNN 用户态。未默认启用实验外设。
- 附内核包、上游内核和 Wi-Fi 源码、开发工具与文档、软件清单和 SHA256SUMS。工程源码及适配补丁见本标签。旧机分项结果不能替代本版上板验收。蓝牙持续回连、屏幕、触控与 NPU 推理仍待验证。
