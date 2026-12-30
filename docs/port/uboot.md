# U-Boot 启动核验｜integration-v0.1.8-rc1

**结论：允许源码合并，不放行新机引导写入。** 本次未写设备、未重启。前期旧机仅替换过 FIT，不能据此认定整段引导包通过。先读[总体流程](../16-integration.md)。

## 问题、来源与取舍

[构建脚本](../../uboot/build-uboot.sh) 固定 radxa/u-boot 和 rkbin；[USB-A 修复](usb.md) 处理 PHY1 和轮询，[按键](keys.md) 保留既有补丁。相对原 main，启动代码有变化，不是单纯文档版。相对旧机测试分支，USB 补丁、boot 模板一致。

Linux 写入 0xe1100001 后，旧机重启进入 U-Boot 读取 0xfdc20200 为零，其他测试值亦为零。可能与前级清零或复位域有关，尚未定因。**一次性 eMMC 未通过**，不发布该命令和实验补丁，不依赖此机制回退。旧机曾通过编译期持久替换做 USB→eMMC→USB；调试选择不是一次性切换。CI=true 下指定调试 eMMC 已验证被拒绝；默认目标 usb0 → mmc1 → mmc0。不要把临时缓存中的最后一次 ELF 当作实际引导，缓存曾是 eMMC 优先。

## 12 月 30 日核验记录（SHA256，仅用于审计）

|对象|实测|
|---|---|
|旧机 eMMC 8 MiB 处 1,650,176 字节 FIT|`6424b740bc0c21c93c3619604c56c6f473f094a3e6a0d969448235f753a6099c`，只读回读与先前 USB 优先基线一致|
|候选重建 FIT|`78a1ba8d8e51a60365e692793a00b14633e3fd71a68b92e66f58a29a23744987`|
|旧机 LBA64 起 301056 字节|`1f6d74abf6ce1fdbf8b29f86b14345f8a63f73d691e73d943a66d48d4ef1920f`|
|候选 idbloader.img|`44b0fde3bc49b2284334cd32dd440b21df31c4e87e5a2b842021cc4cea29e946`，不等于旧机同范围|
|旧机 LBA64 至 32 MiB 前|`954f862a0f035e4ce8eade8b71708b1533d0fc0b28dcdebfb01d3f347805e4b5`|
|候选合包|`27a4027ffb6d0d3a4353340fd062adc637b8655456897e84eee51a17b80494ec`，33,521,664 字节，包内 idbloader 在 0，FIT 在 8,355,840。不是整盘镜像|
|候选 Linux DTB|`e72fd666f649fb89fd7e3c58e3eb1fa5576896f1d24a217ff028b6b6ec6645f7`，133429 字节，非旧机蓝牙或相机覆盖版|

`dumpimage -T flat_dt -p 0` 提取新旧 FIT 程序，各 1367936 字节，5 字节不同，均在编译时间 20:10:13 / 22:37:22；归一化时间后全等。两个程序都有 `boot_targets=usb0 mmc1 mmc0`。`dumpimage -l` 其余六段 ATF 与引导 FDT 哈希一致。模拟 FIT 测试通过四类拒绝、前后哨兵、回读及重复跳过。**这些结论不覆盖 DDR、SPL 在新机上的行为，也不能把整个 idbloader 差异归为时间戳。**

## 下轮放行条件

- 候选默认 DTS、configs 和 boot 模板相对 8ee06a6 未改。与早期试验 Linux DTB 相比，主线保留 NPU/IOMMU 和 OPP 调整，不含实验 reboot 标记。DTC 在 video-codec@fdea0400 和 rga@fdeb0000 有重复单元地址告警，需核对启用状态及设备占用。
- 旧机当前根 /dev/sda2，内核 root=UUID=e11b00a0-0000-4000-8000-000000000002。先离线审计[成品存储隔离](storage.md)，再在旧机保留原引导验证新盘。测试串口按键、冷启、无盘回退、有线管理和屏幕链路。
- 新机前级及原厂恢复路径未知。保留原厂备份及其哈希；不能确认恢复、原生 USB 兼容性、板型或电源则停止。绝不能因为黑屏而先覆盖引导、GPT 或 p3。首测按[面板清单](panel.md)进行。
