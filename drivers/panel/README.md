# panel：内屏与背光驱动

来源：旧 E11 项目 `firmware/panel-drv/`，在 fnOS 6.18.18 上实测点亮 720×1280 内屏并固化。

| 文件 | 说明 |
|---|---|
| `e11_panel.c` | `mipi_dsi_driver`，匹配 `simple-panel-dsi` / `e11,panel`；从 DT 读取 `panel-init-sequence`（375 B）、`dsi,lanes/format/flags`；`probe()` 后延迟 3 秒 `mipi_dsi_attach()` 避免 DRM 聚合 `-22`；在 `prepare()` 里发初始化序列，遇到 `0x11` 前自动补 `B9 00 00 00` 切回 page0 |
| `e11_backlight.c` | 背光时钟 + PMU_GRF pin19 IOMUX + PWM4 寄存器配置；加载后需 rebind `pwm4` |

**2026-12-30 主线 6.18.70 实测**：E11 已有 `fe060000.dsi.0`；原 `mipi_dsi_driver` 无需改写，临时加载 `backlight` 与 `e11_panel.ko` 后，375 字节初始化序列生效，延迟 attach 成功。`card1-DSI-1` connected/enabled，fb0 720×1280，HDMI 声卡出现。仅验证了内核链路，未确认物理背光、旋转或桌面。`e11_backlight.ko` 已编译但未加载，PWM4 仍 disabled。暂不改启动配置。
