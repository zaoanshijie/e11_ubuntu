// SPDX-License-Identifier: GPL-2.0
/*
 * e11-panel.c - MIPI DSI panel driver for AIUniBOX E11 built-in display
 *
 * 面板：720x1280，4 lane DSI，初始化序列来自原厂 DTB 的 panel-init-sequence
 * （Rockchip 私有格式：dtype + delay_ms + payload_len + payload）
 *
 * 飞牛内核自带的 panel-simple 是标准上游版本，不认 "simple-panel-dsi"
 * 这个 compatible，也不解析 panel-init-sequence，所以单独写这个模块。
 */

#include <linux/backlight.h>
#include <linux/delay.h>
#include <linux/gpio/consumer.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/regulator/consumer.h>
#include <linux/workqueue.h>

#include <drm/drm_mipi_dsi.h>
#include <drm/drm_modes.h>
#include <drm/drm_panel.h>
#include <drm/drm_print.h>

#include <video/mipi_display.h>

#define DRV_NAME "e11-panel"

struct e11_panel {
	struct drm_panel panel;
	struct mipi_dsi_device *dsi;
	struct regulator *supply;
	struct gpio_desc *reset_gpio;
	struct backlight_device *backlight;
	const u8 *init_seq;
	u32 init_len;
	bool prepared;
	bool enabled;
	bool attached;
	struct delayed_work attach_work;
};

/*
 * 720x1280，像素时钟取 63158kHz。
 *
 * 原来用原厂 DTB 的 64468kHz，但实测 dclk_vp1 的父时钟只能是 GPLL(1200MHz)，
 * 8 位分频器能到的最接近值是 1200/19 = 63.157894MHz。模式时钟必须和实际
 * dclk 一致，否则 DSI 的 lane rate（按 mode->clock 算）会比 VOP 的像素流快，
 * 每行会欠载。代价是刷新率约 58.8Hz 而不是 60Hz。
 * 时序（hfp 45 / hsync 4 / hbp 45，vfp 20 / vsync 4 / vbp 16）保持原厂值不变。
 */
static const struct drm_display_mode e11_default_mode = {
	.clock		= 63158,
	.hdisplay	= 720,
	.hsync_start	= 765,
	.hsync_end	= 769,
	.htotal		= 814,
	.vdisplay	= 1280,
	.vsync_start	= 1300,
	.vsync_end	= 1304,
	.vtotal		= 1320,
	.flags		= DRM_MODE_FLAG_NHSYNC | DRM_MODE_FLAG_NVSYNC,
};

static inline struct e11_panel *to_e11_panel(struct drm_panel *panel)
{
	return container_of(panel, struct e11_panel, panel);
}

static int e11_send_seq(struct e11_panel *ctx, const u8 *seq, u32 len)
{
	u32 i = 0;
	int ret;
	bool page0_restored = false;

	while (i + 3 <= len) {
		u8 dtype = seq[i];
		u8 delay = seq[i + 1];
		u8 plen = seq[i + 2];
		const u8 *payload = seq + i + 3;

		if (i + 3 + plen > len) {
			dev_warn(&ctx->dsi->dev, "truncated seq at %u\n", i);
			break;
		}

		/*
		 * 原厂面板序列开头是 B9 f1 12 87（切到厂商 command page），
		 * 结尾直接在厂商 page 里发了 0x11 (Sleep Out) 和 0x29 (Display On)。
		 *
		 * ILI / JD 系面板 IC 的 0x11 / 0x29 只在 page 0 生效：停留在厂商
		 * page 时这两条会被忽略，面板既不 sleep out 也不 display on，
		 * 结果就是永远全黑（背光也可能因为 IC 内部使能没开而不亮）。
		 *
		 * 所以第一次遇到 0x11 之前，先补一条 B9 00 00 00 切回 page 0。
		 * 用 generic_write（和原厂发 B9 的方式一致），失败只告警不中断。
		 */
		if (!page0_restored && plen >= 1 && payload[0] == 0x11) {
			static const u8 back_to_page0[4] = { 0xb9, 0x00, 0x00, 0x00 };

			ret = mipi_dsi_generic_write(ctx->dsi, back_to_page0,
						     sizeof(back_to_page0));
			if (ret < 0)
				dev_warn(&ctx->dsi->dev,
					 "B9 00 00 00 (page 0) failed: %d\n", ret);
			else
				dev_info(&ctx->dsi->dev,
					 "inserted B9 00 00 00 before 0x11\n");
			page0_restored = true;
		}

		switch (dtype) {
		case MIPI_DSI_DCS_SHORT_WRITE:
		case MIPI_DSI_DCS_SHORT_WRITE_PARAM:
		case MIPI_DSI_DCS_LONG_WRITE:
			ret = mipi_dsi_dcs_write_buffer(ctx->dsi, payload, plen);
			break;
		default:
			ret = mipi_dsi_generic_write(ctx->dsi, payload, plen);
			break;
		}

		if (ret < 0) {
			dev_err(&ctx->dsi->dev,
				"seq cmd 0x%02x (len %u) failed: %d\n",
				dtype, plen, ret);
			return ret;
		}

		if (delay)
			msleep(delay);

		i += 3 + plen;
	}

	return 0;
}

/*
 * 供电 / 复位脚在 probe 里用 devm 方式取。
 *
 * 注意：曾经试过把它们推迟到 prepare() 才取（想避免 probe 因为 regulator
 * 还没就绪而 -EPROBE_DEFER），结果在亮屏路径里调 regulator_get() 把系统
 * 挂死过一次。那条路不通，保留 probe 里取的做法。
 *
 * probe defer 的代价是：开机时面板可能赶不上 rockchipdrm 的第一次聚合 bind
 * （dsi->panel_bridge 还是 NULL -> drm_bridge_attach(encoder, NULL, ...) 返回
 * -EINVAL），表现为开机后 DRM 整体不 bind。面板节点已经去掉 power-supply
 * （供电由 vcc3v3-lcd0-n 的 regulator-always-on 负责），所以实际不会 defer；
 * 另外还有 e11-panel-reprobe.service 在 multi-user 之后补一次 re-probe 兜底。
 */
static int e11_panel_prepare(struct drm_panel *panel)
{
	struct e11_panel *ctx = to_e11_panel(panel);
	int ret;

	if (ctx->prepared)
		return 0;

	ret = regulator_enable(ctx->supply);
	if (ret) {
		dev_err(&ctx->dsi->dev, "power on failed: %d\n", ret);
		return ret;
	}

	/* reset-gpios 是 ACTIVE_LOW：1 = 拉低复位，0 = 释放 */
	gpiod_set_value_cansleep(ctx->reset_gpio, 1);
	msleep(20);
	gpiod_set_value_cansleep(ctx->reset_gpio, 0);
	msleep(120);

	/*
	 * 初始化序列必须在 prepare() 里发：dw-mipi-dsi 在 pre_enable 之后
	 * 才把控制器切到 command mode（见 dw_mipi_dsi_mode_set 结尾的
	 * "Switch to cmd mode for panel-bridge pre_enable & panel prepare"），
	 * 而 bridge 的 atomic_enable 会先把控制器切到 VIDEO mode，
	 * 那之后再发 DCS 命令会 "failed to write command FIFO" / -ETIMEDOUT。
	 */
	ret = e11_send_seq(ctx, ctx->init_seq, ctx->init_len);
	if (ret) {
		dev_err(&ctx->dsi->dev, "panel init sequence failed: %d\n", ret);
		regulator_disable(ctx->supply);
		return ret;
	}

	/*
	 * 诊断用的 DCS 读已移除。
	 *
	 * 教训：mipi_dsi_dcs_read() 放在 prepare() 里（开机 modeset 的关键路径）
	 * 会一直等面板回应，面板不应答就把启动挂死（试过一次，只能刷机）。
	 * 需要读面板寄存器时，放在 re-probe 路径（DRM 已 bind）才安全：
	 *   echo fe060000.dsi.0 > /sys/bus/mipi-dsi/drivers_probe
	 * 那时读到过 0x0A=0x9c（Display On）、0x0C=0x70（RGB888）。
	 */

	/*
	 * 面板自带的背光控制。
	 *
	 * 原厂 DTB 的 panel-init-sequence 里没有 0x51 / 0x53，但原厂是 Android
	 * 带屏终端，亮度是 Android 的 lights HAL 在运行时通过 DCS 下发的。
	 * Linux 下没人发，面板 IC 的 BCL/DD/BL 位就一直关着，背光不亮。
	 *  0x51 = Write Display Brightness（0xff 最亮）
	 *  0x53 = Write CTRL Display（0x24 = BIT5 BL + BIT2 BCTRL）
	 * 发失败只告警，不影响已经点亮的显示。
	 */
	{
		static const u8 bl_brightness[] = { 0x51, 0xff };
		static const u8 bl_enable[] = { 0x53, 0x24 };
		int r;

		r = mipi_dsi_dcs_write_buffer(ctx->dsi, bl_brightness,
					     sizeof(bl_brightness));
		if (r < 0)
			dev_warn(&ctx->dsi->dev, "0x51 brightness failed: %d\n", r);

		r = mipi_dsi_dcs_write_buffer(ctx->dsi, bl_enable,
					     sizeof(bl_enable));
		if (r < 0)
			dev_warn(&ctx->dsi->dev, "0x53 BL enable failed: %d\n", r);
		else
			dev_info(&ctx->dsi->dev, "panel backlight enabled (0x51/0x53)\n");
	}

	ctx->prepared = true;
	return 0;
}

static int e11_panel_unprepare(struct drm_panel *panel)
{
	struct e11_panel *ctx = to_e11_panel(panel);

	if (!ctx->prepared)
		return 0;

	regulator_disable(ctx->supply);
	ctx->prepared = false;
	return 0;
}

static int e11_panel_enable(struct drm_panel *panel)
{
	struct e11_panel *ctx = to_e11_panel(panel);

	if (ctx->enabled)
		return 0;

	/* 初始化序列已经在 prepare() 里发完，这里只开背光 */
	if (ctx->backlight)
		backlight_enable(ctx->backlight);

	ctx->enabled = true;
	dev_info(&ctx->dsi->dev, "panel enabled\n");
	return 0;
}

static int e11_panel_disable(struct drm_panel *panel)
{
	struct e11_panel *ctx = to_e11_panel(panel);

	if (!ctx->enabled)
		return 0;

	if (ctx->backlight)
		backlight_disable(ctx->backlight);

	ctx->enabled = false;
	return 0;
}

static int e11_panel_get_modes(struct drm_panel *panel,
			       struct drm_connector *connector)
{
	struct drm_display_mode *mode;

	mode = drm_mode_duplicate(connector->dev, &e11_default_mode);
	if (!mode)
		return -ENOMEM;

	mode->type = DRM_MODE_TYPE_DRIVER | DRM_MODE_TYPE_PREFERRED;
	drm_mode_set_name(mode);
	drm_mode_probed_add(connector, mode);

	connector->display_info.width_mm = 62;
	connector->display_info.height_mm = 110;
	connector->display_info.bpc = 8;

	return 1;
}

static const struct drm_panel_funcs e11_panel_funcs = {
	.prepare	= e11_panel_prepare,
	.unprepare	= e11_panel_unprepare,
	.enable		= e11_panel_enable,
	.disable	= e11_panel_disable,
	.get_modes	= e11_panel_get_modes,
};

static void e11_panel_attach_work(struct work_struct *work)
{
	struct e11_panel *ctx = container_of(work, struct e11_panel,
					      attach_work.work);
	struct device *dev = &ctx->dsi->dev;
	int ret;

	/*
	 * 关键：延迟 attach。
	 * panel probe 是在 dsi 的 probe 内部被同步调起的（mipi_dsi_host_register
	 * -> mipi_dsi_device_register_full -> mipi_dsi_drv_probe）。若这里立刻
	 * mipi_dsi_attach，Rockchip 的 host_attach 会在 dsi 自己还没 probe 完时
	 * 去 rockchip_drm_bind，dsi component 未 ready 导致 bind -22，整个 DRM
	 * 聚合失败并 cleanup Oops。
	 * 放到 delayed work 里，dsi probe 先正常返回，DRM 聚合先完成，
	 * 3 秒后再把 panel 挂上 dsi bridge。
	 */
	ret = mipi_dsi_attach(ctx->dsi);
	if (ret < 0) {
		dev_err(dev, "delayed mipi_dsi_attach failed: %d\n", ret);
		return;
	}
	ctx->attached = true;
	dev_info(dev, "delayed mipi_dsi_attach ok\n");
}

static int e11_panel_probe(struct mipi_dsi_device *dsi)
{
	struct device *dev = &dsi->dev;
	struct device_node *np = dev->of_node;
	struct e11_panel *ctx;
	const void *seq;
	int len = 0;
	u32 lanes = 4, format = 0, flags = 0;
	int ret;

	ctx = devm_kzalloc(dev, sizeof(*ctx), GFP_KERNEL);
	if (!ctx)
		return -ENOMEM;

	ctx->dsi = dsi;
	mipi_dsi_set_drvdata(dsi, ctx);

	ctx->supply = devm_regulator_get(dev, "power");
	if (IS_ERR(ctx->supply)) {
		ret = PTR_ERR(ctx->supply);
		if (ret != -EPROBE_DEFER)
			dev_err(dev, "failed to get power supply: %d\n", ret);
		return ret;
	}

	ctx->reset_gpio = devm_gpiod_get(dev, "reset", GPIOD_OUT_LOW);
	if (IS_ERR(ctx->reset_gpio)) {
		ret = PTR_ERR(ctx->reset_gpio);
		if (ret != -EPROBE_DEFER)
			dev_err(dev, "failed to get reset gpio: %d\n", ret);
		return ret;
	}

	ctx->backlight = devm_of_find_backlight(dev);
	if (IS_ERR(ctx->backlight)) {
		if (PTR_ERR(ctx->backlight) != -EPROBE_DEFER)
			dev_warn(dev, "no backlight\n");
		ctx->backlight = NULL;
	}

	of_property_read_u32(np, "dsi,lanes", &lanes);
	of_property_read_u32(np, "dsi,format", &format);
	of_property_read_u32(np, "dsi,flags", &flags);

	dsi->lanes = lanes;
	dsi->format = (enum mipi_dsi_pixel_format)format;
	dsi->mode_flags = flags;

	seq = of_get_property(np, "panel-init-sequence", &len);
	if (!seq || len <= 0) {
		dev_err(dev, "no panel-init-sequence\n");
		return -EINVAL;
	}
	ctx->init_seq = seq;
	ctx->init_len = len;

	dev_info(dev, "%u lanes, fmt %u, flags 0x%x, init seq %d bytes\n",
		 lanes, format, flags, len);

	drm_panel_init(&ctx->panel, dev, &e11_panel_funcs,
		       DRM_MODE_CONNECTOR_DSI);

	drm_panel_add(&ctx->panel);

	/* 不在 probe 里同步 attach，交给 delayed work（见函数注释） */
	INIT_DELAYED_WORK(&ctx->attach_work, e11_panel_attach_work);
	schedule_delayed_work(&ctx->attach_work, msecs_to_jiffies(3000));

	dev_info(dev, "e11 panel probed\n");
	return 0;
}

static void e11_panel_remove(struct mipi_dsi_device *dsi)
{
	struct e11_panel *ctx = mipi_dsi_get_drvdata(dsi);

	cancel_delayed_work_sync(&ctx->attach_work);
	if (ctx->attached)
		mipi_dsi_detach(dsi);
	drm_panel_remove(&ctx->panel);
}

static const struct of_device_id e11_panel_of_match[] = {
	{ .compatible = "simple-panel-dsi" },
	{ .compatible = "e11,panel" },
	{ }
};
MODULE_DEVICE_TABLE(of, e11_panel_of_match);

static struct mipi_dsi_driver e11_panel_driver = {
	.probe	= e11_panel_probe,
	.remove	= e11_panel_remove,
	.driver = {
		.name		= DRV_NAME,
		.of_match_table	= e11_panel_of_match,
	},
};
module_mipi_dsi_driver(e11_panel_driver);

MODULE_AUTHOR("Hana for E11");
MODULE_DESCRIPTION("AIUniBOX E11 720x1280 MIPI DSI panel");
MODULE_LICENSE("GPL v2");
