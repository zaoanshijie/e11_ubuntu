# E11 新机屏幕首测｜DSI 面板

**准入：先完成[启动核验](uboot.md)。RC8 先在旧机完成 USB 验收，再按[新机流程](../E11-RC8.md)准备。** 新机未接入；旧机屏损坏，不能从黑屏判断内核是否启动。

## 遇到的问题与依据
原先担心主线 DRM bridge 不创建 DSI 子设备，准备改为 platform_driver。实际已有 `fe060000.dsi.0`，无需先改驱动模型。见 [面板实现](../../drivers/panel/e11_panel.c)、[板级 DTS](../../dts/rk3566-e11.dts) 的 `panel@0` 及 [原始记录](../../drivers/panel/README.md)。不要把 HDMI 声卡出现当作面板点亮。

## 候选设备树

重建默认 DTB 中 `/dsi@fe060000` 为 okay，`panel@0` 未显式禁用，compatible 为 simple-panel-dsi，初始化序列 375 字节；`/pwm@fe6e0000` 为 okay。这只证明节点可用，不等价于 PWM 波形输出或屏幕发光。

## 旧机取证
6.18.70 临时加载 backlight 依赖和 e11_panel.ko，使用 DT 375 字节序列，约 3 秒后 attach；DSI connected/enabled，fb0 720×1280。未启用直接操作寄存器的背光模块。新版本未默认装载此面板模块。

## 新机操作顺序
1. 保留原厂系统，先拍下原厂屏幕方向与亮度；记录板号、面板型号、存储容量和恢复方式。如与旧机不符即停。先在旧机验证同一批产物，不要把新机当首测对象。
2. 仅在已有兼容 USB 启动能力时试独立 U 盘。先确认串口或有线管理可用，检查 `findmnt -no SOURCE /`、`lsblk -f`、`cat /proc/cmdline`。必须是目标 USB 根；不满足就停止，不尝试用新 FIT 修黑屏。
3. 不带相机、蓝牙覆盖层。先记录以下只读基线，再检查同批内核配置、模块签名策略与 `modinfo -F vermagic ./e11_panel.ko`。没有匹配模块，回构建机按 drivers/panel/Makefile 重编，禁止强制加载。

```sh
uname -r
ls /sys/bus/mipi-dsi/devices/
cat /sys/class/drm/*DSI*/status /sys/class/drm/*DSI*/enabled
ls /sys/class/backlight/
cat /sys/class/graphics/fb0/virtual_size
```

4. 板型、电源和 DSI 时序一致且未绑定其他面板时才临时加载依赖和面板；不要写 modules-load。等待延时 attach 后复查上述节点及内核日志。无 DSI 子设备先查 DT；有子设备无绑定查 compatible/依赖；有 fb 无光查[背光](backlight.md)。禁止盲目 rebind 或同时换内核和引导。
5. 记录白、黑、红绿蓝纯色、四角裁切、桌面方向、亮度、触控坐标、重启结果。方向最后单测，见[触控](touch.md)。异常时保留串口日志；若只动了临时模块，正常关机后移除测试盘，按已核实的原厂路径恢复。出现异常发热、闪屏或电源故障立即停止供电测试。

**验收空表**：板号 / 原始启动方式 / 镜像摘要 / 根 UUID / 模块版本 / DSI 状态 / 实际可见画面 / 背光 / 触控 / 冷启动次数 / 失败日志。不能只填 connected。
