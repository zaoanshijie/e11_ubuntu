# TMI8150B 云台｜驱动通信通过，机械动作待确认

**依据与问题**：[归档 SPI 片段](../../drivers/camera/peripherals.dtsi)、[历史控制逻辑](../15-fnOS-legacy/repo/firmware/camera57/MotorController.kt) 仅用于核对协议和步数，不是当前内核已绑定的证据。

**进展**：默认 SPI3 disabled。使用带符号的 E11 DTB 运行 `bash scripts/build-camera-dtb-lab.sh /path/to/base.dtb`，仅在独立目录生成相机和云台联合 DTB。旧机单次 RAM 启动后枚举 spi:tmi8150b，SPI3 M0 占 GPIO4_A6、B0、B2、B3，I2C2 M1 占 B4、B5。GPIO3_D2 未被占用。枚举只证明设备树生效。

归档 peripherals.dtsi 有 spi-lsb-first，但旧机 pan57.c 在传输前用 SPI_IOC_WR_MODE 写入 mode 0，按 16 位、1 MHz 操作。实验覆盖层遵循实际程序的设置，未沿用旧 DTB 的数字 phandle。只启用 CS0，未绑定通用 spidev。

**驱动**：用 [相机构建脚本](../../scripts/build-camera-lab.sh) 生成 e11_pan.ko。手工加载后 spi3.0 绑定 e11-pan，GPIO3_D2 输出低，check 仅 root 可写。默认模式仅允许 read，三次均读到 00/01/1f 为 81 50 00。无效命令返回 EINVAL，默认运动请求返回 EPERM。

**现场实验**：要求有人观察、无遮挡、远离限位且可立即断电。手工加载模块时显式传 allow_jog=1 才允许向 /sys/bus/spi/devices/spi3.0/check 写 left4 或 right4。每次检查 ID、配置和目标步数回读，启动后等待 650 ms 再发停止指令。另设 1 秒内核定时器拉低使能，可向同目录 stop 写 stop 直接撤销使能。软件保护无法替代物理断电。没有绝对位置反馈，不支持归零、连续运动或自动部署。

**实测**：在 read 上电等待期间发 stop 返回 ECANCELED，未发送 SPI 消息。现场获准后两组四步往返均读回左 10 05、右 0f fa，累计 101 条 SPI 消息，0 错误，使能恢复为低。寄存器计数不能用于认定实际转角或精确回位。

**光学复核**：现场观察前两组未见动作。完成相机格式配置后，板上运行 `python3 scripts/test-pan-optical.py` 默认只比较两帧静止画面。仅在上述现场条件下启用 allow_jog 并加 `--supervised`，执行一组四步往返，失败时检查位置，不自动补偿。全程只在内存中比较 RAW10 绿像素水平梯度，不存图、不联网。

连续取帧的宽间距梯度测试得到静止 +2 px、左指令 −90 px、右指令 +82 px。相关系数相对零位移仅改善约 0.067，串口未收全最终回位结果。四组后 SPI 累计 193 条，0 错误，重新加载默认禁用运动的模块。图像有相反方向位移迹象，但缺少固定标靶和现场确认，不能据此认定机械动作通过。步数寄存器单位与电机物理步距的关系未校准。
