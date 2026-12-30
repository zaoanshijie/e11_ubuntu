# 存储、USB 根与安装边界

**问题与依据**：[组装脚本](../../scripts/build-image.sh)、[首启逻辑](../../rootfs/overlay/usr/local/sbin/e11-data-init.sh)、[存储预检](../../tools/e11-storage.py)。USB 与 eMMC 同时在线时不能靠枚举顺序认盘，旧 U-Boot 读稀疏 Image 慢。0f76aec 为 USB 写密实 Image、按文件系统 UUID 定根；移除 USB 的 /data 自动挂载和初始化脚本、屏蔽对应服务。

**已验**：旧机 USB 根 /dev/sda2；a957d7b 的 e11-info、e11-install --check 只读。检查 GPT、容量、inode、ext4 一致性及使用状态。`python3 tools/dev/test-storage.py` 做拒绝测试；`tools/dev/test-migrate.py` 曾在离线 loop 验双向保护区，不是实盘迁移。活动桌面不是离线一致源。

**关键区别**：传统整盘 eMMC 产物带有首次启动修 GPT/格式化 p3 的机制，不能当作保数据更新包。e11-install 没有开放真实写入，将来也只允许现有目标 p1/p2，禁止改引导、分区表、p3 或借首启间接改动。开发 FIT 工具与离线迁移工具不进系统。

**后续**：对最终 USB 成品离线查 fstab、屏蔽链接、脚本不存在、根 UUID 和 initramfs，再核对旧机前后分区摘要；不满足任一项不进新机。
