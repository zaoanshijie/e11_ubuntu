# TMI8150B 云台｜待开发

**依据与问题**：[归档 SPI 片段](../../drivers/camera/peripherals.dtsi)、[历史控制逻辑](../15-fnOS-legacy/repo/firmware/camera57/MotorController.kt) 仅用于核对协议和步数，不是当前内核已绑定的证据。

**进展**：默认 SPI3 disabled。使用带符号的 E11 DTB 运行 `bash scripts/build-camera-dtb-lab.sh /path/to/base.dtb`，仅在独立目录生成相机和云台联合 DTB。旧机单次 RAM 启动后枚举 spi:tmi8150b，SPI3 M0 占 GPIO4_A6、B0、B2、B3，I2C2 M1 占 B4、B5。GPIO3_D2 未被占用。枚举只证明设备树生效。

归档 peripherals.dtsi 有 spi-lsb-first，但旧机 pan57.c 在传输前用 SPI_IOC_WR_MODE 写入 mode 0，按 16 位、1 MHz 操作。实验覆盖层遵循实际程序的设置，未沿用旧 DTB 的数字 phandle。只启用 CS0，未绑定通用 spidev。

**驱动**：用 [相机构建脚本](../../scripts/build-camera-lab.sh) 生成 e11_pan.ko。手工加载后 spi3.0 绑定 e11-pan，GPIO3_D2 输出低，check 仅 root 可写。实测无效命令返回 EINVAL，SPI 消息和错误数均为 0。只有显式写入 read 才短暂打开使能，读取 00、01、1f，退出请求拉低使能。读数不代表已确认芯片型号。模块无运动命令，不随系统部署。

**下一步**：有人现场观察且可立即断电时再检查供电、读回和限位，验证急停后才测单轴小步、反向、停止。无位置反馈不做全程归零。默认不启服务。
