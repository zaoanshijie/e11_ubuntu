# USB-A 与组合 PHY1

**问题与资料**：仅修改 boot_targets 不能保证 U 盘可见。参见 [PHY 补丁](../../uboot/usbboot/e11-phy.patch)、[USB 供电和扫描](../../uboot/usbboot/usbboot.patch) 与提交 be5a8b4。按 E11 USB-A 走 combo PHY1，并限制端口复位轮询，避免坏盘无限等待。

**结果**：与 0f76aec 的密实 Image、独立根 UUID 配套，旧机插盘可到 USB 根。USB-A 读取成功不代表 Type-C 主机或下载模式已验。

**复测**：观察串口的枚举、分区、boot.scr、Image/uInitrd 与内核根 UUID。无盘应按已知可恢复的测试系统回落；已进入 Linux 后卡根不保证自动回落。更换盘型、热重启、无启动文件的盘分别记录超时。不要因黑屏直接改 PHY 或重写引导。
