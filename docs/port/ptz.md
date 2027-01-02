# TMI8150B 云台｜待开发

**依据与问题**：[归档 SPI 片段](../../drivers/camera/peripherals.dtsi)、[历史控制逻辑](../15-fnOS-legacy/repo/firmware/camera57/MotorController.kt) 仅用于核对协议和步数，不是当前内核已绑定的证据。

**进展**：默认 SPI3 disabled。使用带符号的 E11 DTB 运行 `bash scripts/build-camera-dtb-lab.sh /path/to/base.dtb`，仅在独立目录生成相机和云台联合 DTB。旧机单次 RAM 启动后枚举 spi:tmi8150b，SPI3 M0 占 GPIO4_A6、B0、B2、B3，I2C2 M1 占 B4、B5。GPIO3_D2 未被占用。枚举只证明设备树生效。

归档 peripherals.dtsi 有 spi-lsb-first，但旧机 pan57.c 在传输前用 SPI_IOC_WR_MODE 写入 mode 0，按 16 位、1 MHz 操作。实验覆盖层遵循实际程序的设置，未沿用旧 DTB 的数字 phandle。只启用 CS0，未绑定通用 spidev。

**下一步**：先核引脚复用、片选、供电、限位和急停，在独立测试 DTB 开总线。有人现场观察且可立即断电时才测单轴小步、反向、停止；无位置反馈不做全程归零。默认不启服务。
