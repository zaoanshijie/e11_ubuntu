# panel：内屏与背光驱动

来源：旧 E11 项目 `firmware/panel-drv/`，在 fnOS 6.18.18 上实测点亮 720×1280 内屏并固化。

| 文件 | 说明 |
|---|---|
| `e11_panel.c` | `mipi_dsi_driver`，匹配 `simple-panel-dsi` / `e11,panel`；从 DT 读取 `panel-init-sequence`（375 B）、`dsi,lanes/format/flags`；`probe()` 后延迟 3 秒 `mipi_dsi_attach()` 避免 DRM 聚合 `-22`；在 `prepare()` 里发初始化序列，遇到 `0x11` 前自动补 `B9 00 00 00` 切回 page0 |
| `e11_backlight.c` | 背光时钟 + PMU_GRF pin19 IOMUX + PWM4 寄存器配置；加载后需 rebind `pwm4` |

**主线适配要点（未完成）**：主线 `drivers/gpu/drm/rockchip/dw-mipi-dsi-rockchip.c` 采用 `drm_bridge` + OF graph，不再以 `mipi_dsi_host_register` 同步创建子设备，因此 `e11_panel.c` 直接以 `mipi_dsi_driver` 注册预计不会 probe。推荐改为 `platform_driver` + `drm_panel`（详见 `docs/04-工程移植指南.md` §5.2），保留 delayed attach / prepare 时序与序列注入逻辑。`e11_backlight.c` 需核对 6.18 头文件后重编。
