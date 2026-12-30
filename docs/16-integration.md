# E11 集成与下轮验收｜2026-12-30

**integration-v0.1.8-rc1 是源码预发布，不是刷机镜像。** 旧机为 RK3566、Ubuntu 24.04、Linux 6.18.70、USB 根，屏幕损坏。下述实测来自旧机不同试验阶段，不能合并解释为候选整机开箱可用。新机没有接入。先看 [U-Boot 核验](port/uboot.md) 与 [新机首测](port/panel.md)。

## 1. 集成范围与复现

- 远端 main 起点 `8ee06a6`，保留原有 NPU、归档和 CI。合入 `be5a8b4`、`0f76aec` 的 USB 引导修复，`a957d7b` 存储预检及 `2207e59` 至 `9bf9434` 的驱动历史。增量入口、镜像工具注入、构建镜像源切换、FIT 与 loop 测试单独整理；不带调试二进制、个人配置或已失效的重启命令。
- 依赖以 [CI](../.github/workflows/build.yml) 为准。在独立 Linux 构建目录清除调试变量，按下表执行。`E11_CACHE` 可给定固定版本源码归档目录，`E11_APT_MIRROR` 仅用于构建，不能把代理写进 rootfs。先核对源码来源和摘要；不同提交不得混用 out。

|阶段|入口|放行条件|
|---|---|---|
|引导|`bash scripts/lab.sh uboot`|核对实际 FIT 的 boot_targets、ATF、FDT、前级和偏移，不看上一次构建树|
|板级|`bash scripts/lab.sh dtb`|板型正确、实验重启标记不存在，核查 DTC 告警|
|内核|`bash scripts/lab.sh kernel`|kernelrelease、模块 vermagic、DTB 与归档一致|
|根系统|`bash scripts/lab.sh rootfs`|隔离主机、具备 sudo/QEMU；检查依赖和模块加载清单|
|组装|`bash scripts/lab.sh image`|先在离线副本核对 GPT、UUID、boot.scr、initrd、密实 Image、fstab 和首启隔离|
|回归|`python3 tools/dev/test-storage.py`、`python3 tools/dev/test-fit.py out/u-boot.itb`|拒绝错误输入，模拟写入前后哨兵一致。不得把模拟测试当实盘授权|

本次修正干净内核树在配置前查询 kernelrelease 的失败：先合配置、syncconfig，再校验版本。实验入口不再要求一次性 eMMC 标记。合并后的 DTB 可编译；**未完成该提交的全量镜像和冷启动验证**。以前 out-p1 的摘要和实测不能替代本次。历史版本说明仅用于追溯。

## 2. 每项问题、来源、证据与待办

|分册|已知结果|下次判定点|
|---|---|---|
|[U-Boot](port/uboot.md)|FIT 程序差异定位至编译时间|前级、整包与真实冷启动|
|[USB PHY](port/usb.md)|旧机能从 USB 启动|多种盘型及无盘回退|
|[按键](port/keys.md)|旧版恢复模式有记录|新板不能假定阈值一致|
|[存储](port/storage.md)|预检只读，迁移仅 loop|禁止 GPT、引导区、p3 写入及间接首启写入|
|[以太网](port/ethernet.md)|旧机千兆管理链路|冷启、吞吐、断线恢复|
|[面板](port/panel.md)|临时模块建立 DSI 链路|物理显示、方向|
|[背光](port/backlight.md)|仅编译|确认极性、PWM 和时钟|
|[触控](port/touch.md)|未识别|原厂取证、四角校准|
|[WiFi](port/wifi.md)|双频扫描|入网与重连|
|[蓝牙](port/bluetooth.md)|WiFi 就绪后发现设备|独立冷启、配对和共存|
|[ACM8623](port/audio.md)|用户听到无杂音|保护位、恢复|
|[GC2083](port/camera.md)|1080p RAW10 约 30 fps|校色、曝光、长稳|
|[D-PHY](port/csi.md)|PM 下溢修正后未再复现|整机睡眠恢复|
|[DW CSI-2](port/dw-csi.md)|双 lane|冷启和错误计数|
|[VICAP](port/vicap.md)|id0 采集|丢帧与 DMA 统计|
|[转色与软编](port/rgb.md)|75 帧回环|优化实际 12 fps|
|[RGA](port/rga.md)|合成色条两组通过|摄像头端到端性能|
|[Mali](port/mali.md)|离屏像素与 IRQ 通过|着色器和桌面|
|[Hantro VPU](port/vpu.md)|48 帧硬解像素一致|GStreamer CRITICAL 待查|
|[RKVENC](port/rkvenc.md)|确认补丁候选|隔离编译后再议上板|
|[NPU](port/npu.md)|沿用 main，不是今晚实测|验证 OPP、IOMMU、推理|
|[云台](port/ptz.md)|未驱动|在场限位和急停|

## 3. 下轮顺序与停止条件

1. **旧机先行**。保留原 U-Boot 和已验证 U 盘，另做候选 USB；核对存储隔离。分别记录三次插盘冷启、一次热重启、无盘回落及有线恢复。无盘回落只在确认 eMMC 系统不会破坏数据后进行。异常记录串口最后阶段，禁止反复刷写试错。
2. **新机只做屏幕首测**。先确认板型、原厂状态、可恢复备份和独立控制渠道。若原厂引导不支持该 USB 方式，停下制定单独方案，不能把覆盖 U-Boot 作为默认前置动作。确认根位于测试 U 盘后，按面板→背光→触控→旋转分别验证，单次只变一项。
3. **不默认装载实验栈**。蓝牙和相机 dtso 不是默认 DTS；WiFi、音频、面板、相机等临时模块不能从源码存在推断已入镜像。摄像头不默认采集或推流。先完成电源、许可、依赖及重复启动回归，再考虑固化。Armbian 最后，backup/restore 暂缓。
4. 每轮保存：提交、内核版本、各文件 SHA256、板型、连接方式、启动源、串口、网络、现象、回退结果。出错时先正常关机，移除测试盘，恢复已确认的路径；若无法确定恢复路径，不开始试验。
