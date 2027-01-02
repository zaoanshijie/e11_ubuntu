# USB-A 与组合 PHY1

## 旧机 USB-A 复核

Innostor 测试盘在 xHCI 下以 480 Mbit/s 枚举，根为 sda2。两次直读启动分区前 128 MiB 分别为 28.0 和 27.4 MB/s。随后两组各三轮读完整个 380 MiB 启动分区，摘要一致。SCSI ioerr_cnt 初值为 1，期间无增量，来源未定。根分区 ext4 错误数为 0，未见断连、复位或 I/O 报错。仅确认当前 USB 2.0 启动及读取路径，未验证 SuperSpeed 或 Type-C。

在上述布局以 root 运行 `bash scripts/test-usb-boot-lab.sh`。脚本要求 sda1 未挂载，使用直接读取并检查每轮摘要和错误计数。另查 `lsusb -t` 和内核日志。

摄像头实验 DTB 热启动后，ioerr_cnt 又为 1。启动阶段 fe8a0000、fe8b0000 和 fe830000 仍报 Runtime PM usage count underflow，见[历史日志](../11-v0.1.4日志分析与修正.md)。未证实它与 SCSI 计数有关，尚不能确认 USB 电源管理正常。

## 6.18.70 PHY 计数修复实验

上述 PHY 的 runtime_status 都为 unsupported。phy_pm_runtime_get_sync 和 phy_pm_runtime_put_sync 对禁用 PM 的设备直接返回，异步 put 却仍减少引用。实验补丁在异步 put 增加同样的检查，保留内核告警机制。仅对独立的 6.18.70 内核副本执行以下步骤，未启用默认构建。

```sh
patch -d "$KDIR" -p1 --fuzz=0 < scripts/e11-phy-pm.patch
make -C "$KDIR" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j4 Image
```

同一台旧机、相同 USB 盘及摄像头联合 DTB，单次 RAM 启动对照，启动串口记录的下溢从 9 条降至 0 条。补丁所得源文件与实测编译输入逐字节一致。三轮 380 MiB 直读摘要与修复前相同，ioerr_cnt 从 1 到 1。GC2083 再测 345 帧通过，停流后传感器和 CSI 均 suspended，未新增下溢。待验证其他 PHY、冷启动和整机休眠恢复，SCSI 初始计数仍待定位。

**问题与资料**：仅修改 boot_targets 不能保证 U 盘可见。参见 [PHY 补丁](../../uboot/usbboot/e11-phy.patch)、[USB 供电和扫描](../../uboot/usbboot/usbboot.patch) 与提交 be5a8b4。按 E11 USB-A 走 combo PHY1，并限制端口复位轮询，避免坏盘无限等待。

**结果**：与 0f76aec 的密实 Image、独立根 UUID 配套，旧机插盘可到 USB 根。USB-A 读取成功不代表 Type-C 主机或下载模式已验。

**复测**：观察串口的枚举、分区、boot.scr、Image/uInitrd 与内核根 UUID。无盘应按已知可恢复的测试系统回落；已进入 Linux 后卡根不保证自动回落。更换盘型、热重启、无启动文件的盘分别记录超时。不要因黑屏直接改 PHY 或重写引导。
