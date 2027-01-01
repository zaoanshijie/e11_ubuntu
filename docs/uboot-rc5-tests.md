# E11 RK3566｜Linux U-Boot RC5 移植、修复与验证记录

**2027-01-01 · integration-v0.1.8-rc5 · 预发布**。覆盖一台旧机的 Ubuntu 24.04.5 / arm64 6.18.70 实测。另一台设备只核对原厂备份，未刷写。本包交付引导组件和配套工具，不含 Ubuntu 整盘镜像。操作指南：`uboot-rc5.md`。

## 为什么分段

在 eMMC 用户区，IDB 与 FIT 之间既有未解释字节，也有四个 64 KiB 轮换槽，包含出厂网络地址、序列号和其他私有记录。只回填几项可见字段不足以恢复原机。RC5 不解析后再重写身份内容；只检查记录目录、版本、长度和边界，原样保留整个间隔及 12–32 MiB 尾段。先前把稀疏基础包直接覆盖整个槽区的做法会清空其余副本；本版明确构造五个 IDB 和两个 FIT。公开段只来自独立构建物，不截取设备镜像。

| 槽 | 内容 | 来源与限制 |
|---|---|---|
| 0x40 | Linux06 主 IDB | DDR v1.21 + 固定双 FIT SPL，识别看门狗标记 |
| 0x440 / 0x840 / 0xC40 / 0x1040 | 4 份 RC1 基线 IDB | ca4de27 既有构建，与实测布局一致，不是 5 份 Linux06；旧 SPL 可能涉及 Android A/B，不能保证其具备主 SPL 的全部恢复行为 |
| 0x4000 | Linux06 主 FIT | BL31 v1.44、BL32 v2.11、U-Boot、FDT；2,078,208 B，余 18,944 B |
| 0x5000 | Linux05 备用 FIT | 同样带 OP-TEE 和一次性切换逻辑，不依赖 Linux06 看门狗；不保护备用程序自身卡死 |

## 修改与证据

1. **USB 枚举。** `uboot/usbboot/` 处理 USB3 PHY 复位及 USB-A 稳定等待，自动顺序 `usb0 mmc1 mmc0`。关闭网络日志与 eMMC 优先调试选项。旧机无卡时扫描 MMC 的个别失败提示并不代表最终根分区失败，验收同时看串口和 Linux `findmnt`。
2. **主 SPL。** `22f0513` 将 Linux 路径从 Android A/B 计数、GPT 分区名查找改为固定 LBA、2 MiB 步长。补上主 FIT 首扇区 I/O 失败绕过备用尝试的问题。不以持续写入 misc 记录启动次数。FIT 哈希用于完整性检查，不等同于启用签名安全启动。
3. **可信固件与脚本。** 旧打包路径虽有 tee.bin 却没有生成 BL32 节点；恢复 OP-TEE 并校验九个载荷。原 fnEnv 缓冲 0x09000000 落在安全内存 0x08400000–0x093FFFFF，实机曾报 SError。RAM 对照后改到 0x00E00000，重新生成脚本 CRC。旧备用存在 OP-TEE 初始化报错，改用 Linux05 后回退测试不再出现。
4. **一次性切换。** `b378832` 增加设备树 reboot-mode、复位模块及命令。原 RK809 复位路径下请求丢失；专用处理器优先级 193，先于 RK809 的 192，仅处理指定请求。主程序消费并清除 0xE1100001，不执行 saveenv。RC5 命令绑定本版补零主槽哈希，设备 CID 在本机生成绑定。RC4 命令不能混用。
5. **卡死恢复。** `8924b69` 在自动启动阶段启用 DW WDT，保留跨复位的临时标志。主 SPL 同时核对复位原因和标记，超时后一次性略过主 FIT；正常交接前解除。主槽正常版约 89 秒；真实卡死测试使用独立约 11 秒注入版，该版未打包。保护不覆盖 DDR、SPL、ATF、OP-TEE、U-Boot 早期初始化、Linux 或用户空间。串口中断进入救援控制台不布防。
6. **Ubuntu 侧。** `aedf7a7` 处理缺少 SMART 磁盘及 NVMe fabrics 的服务状态；`a834289` 缩小 NPU MMIO 至 0xb000，避开 IOMMU，SDIO 固定 3.3 V、50 MHz、4 bit。旧机 NPU 六档调频和 WiFi 双频扫描通过；蓝牙 UART 无有效接收，未合入实验覆盖层。屏幕、背光、触控、旋转未验。系统服务和驱动不随引导包自动更新。eMMC 配套脚本屏蔽数据初始化与 data.mount，不代表已迁移 p3。

## 实机验收矩阵

串口 1500000，结合系统根分区、保护单元、p3 计数和直接回读。下列为脱敏摘要，不公开含身份信息的原始日志或恢复镜像。

| 场景 | 观察结果 | 证据边界 |
|---|---|---|
| 有盘冷启动 | 主 0x4000，九载荷 OK，WDT 启停，USB /dev/sda2 | Linux06 + Linux05 |
| 无盘冷、热启动，插回冷启动 | 存储数量 0→0→1，mmc→mmc→usb，无一次性标记 | 三份串口及实际根分区一致 |
| U 盘常插的切换 | USB → /dev/mmcblk0p2 → /dev/sda2，保护单元 masked/inactive | eMMC 启动后普通 reboot 返回 |
| 主 FIT 标识失效 | `Not fit magic` → 0x5000 → Linux05 → USB | 改首四字节，非所有介质坏块情形 |
| 主程序自动启动卡死 | `LAB06 stall` → 硬复位 → `primary timeout; backup only` → Linux05 | SPL 在判断前会先打印 0x4000；核对实际载荷和版本，而非只看提示 |
| 主 IDB 标识失效 | 备用 IDB 接管，USB 登录 | 早期热启及 Linux05 阶段断电冷启；未逐槽证明 2–5 的选择顺序 |
| 主/双 FIT 首扇区读取失败 | 备用启动 / Maskrom | LAB04 模拟 I/O 失败，不是介质物理故障 |
| 双 FIT 标识都失效 | Linux06 依次拒绝 0x4000、0x5000，返回 BootROM；重新加载 RAM Loader 恢复 | 真实改动 8 字节，普通复位，不是断电测试 |
| 五份 IDB 标识都失效 | 无 SPL、自动枚举 Maskrom，外部 RAM Loader 逐份恢复 | 真实改动 20 字节，普通复位，不是断电测试 |
| 两轮外部恢复 | Linux、RockUSB、RAM Loader 前 32 MiB 相符，恢复后与原备份逐字节一致；系统 running、p3 无写入 | 不是整盘数据审计；仅旧机 |

## 发布包回归

`tools/test-rc5.py` 在 Python 优化模式下对原厂 32 MiB、历史 LBA40 备份分别验证直接合成、导出数据后合成、回读比对和两段保护区不变。历史备份合成结果与旧机当前正常引导区逐字节一致；旧机 Linux GPT 完整备份再次合成也不改变结果。22 个拒绝用例均通过，覆盖 GPT、厂商槽、引导副本、分段篡改、错误摘要、截断、仅厂商区、私有数据损坏、回读不符和覆盖已有文件。未将原始样本、身份条目或串口原文打包。没有独立可信摘要时不能检测所有内容损坏，结构校验不代表认证。

## 构建、来源与限制

源仓库 `https://github.com/zaoanshijie/e11_ubuntu`，本标签 `uboot/build-uboot.sh`、`uboot/check-linux-fit.py`、`tools/dev/`、`dts/rk3566-e11.dts`。使用 Linux、AArch64 交叉工具链、device-tree-compiler、U-Boot 工具与 Python。固定 [Radxa U-Boot](https://github.com/radxa/u-boot/tree/cdbe95ed2fac1255bcc8ea8bf29ab58f3912174e) 与 [Rockchip rkbin](https://github.com/rockchip-linux/rkbin/tree/a8008bfe3c9296f6e44d5aa221e865e450ed921d)。GPL-2.0 对应源码基线与本标签补丁配合使用；Rockchip DDR/BL31/BL32 使用上游二进制，许可证见 ZIP 的 licenses/。内核基线 `ophub/linux-6.18.y@0c57f6dbefdd68d9fcef7ef2818e335d24b2fd99`，模块源在 `once/`，其余来源见仓库 THIRD-PARTY-NOTICES.md。

```sh
# 分别在干净工作树执行，不要共用输出目录
E11_FIXED_SPL=1 E11_WDT=1 bash uboot/build-uboot.sh   # Linux06
E11_FIXED_SPL=1 E11_WDT=0 bash uboot/build-uboot.sh   # Linux05
```

本版取实测构建，不拿重编件替换。独立重编的差异在时间、头部摘要及切换命令绑定值。RC1 备用 IDB 原件 SHA256 `59f3a0a04b5c3df78968f5a63c5e84c57200b0e69974c69298c5298dc2016c4f`。五个 IDB 分别补零至 512 KiB，两个 FIT 分别补零至 2 MiB，在各自段内依次连接；不要跨段拼接。主槽/备用槽校验值由附件和 `e11_merge.py` 锁定。实验组合只在旧机做过分槽写入，尚无新机实际刷写、整段断电恢复或批量设备验证，故为预发布。