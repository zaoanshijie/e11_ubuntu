// SPDX-License-Identifier: GPL-2.0
/*
 * e11_backlight.c - AIUniBOX E11 内屏背光固化模块
 *
 * 点亮内屏背光需要同时满足三个条件（2026-12-05 实测确认）：
 *
 * 1) PWM4 的两个时钟必须真正打开
 *    开机 probe 时 rockchip-pwm 并不 enable 时钟（clk_summary 里
 *    clk_pwm1 / pclk_pwm1 的 enable_cnt = 0），所以 PWM 计数器不跑，
 *    寄存器写入也全部丢失。这里手工 clk_prepare_enable 并一直持有。
 *
 * 2) gpio0-19 的 IOMUX 必须切成 PWM4 (mux=1)
 *    它在 PMU_GRF(0xfdc20000) +0x010 的 bits[7:6]。
 *    Rockchip 的 GRF 是 hiword 写掩码寄存器：普通 writel 会被硬件忽略，
 *    必须写 (mask<<16) | data。pinctrl 的 apply 也没能改成功。
 *
 * 3) PWM 寄存器设成 40kHz / 80% / 正常极性
 *    24MHz 源、prescaler=1：period=600 ticks, duty=483 ticks。
 *
 * 模块加载后保持时钟引用，不卸载即一直生效。幂等，可重复 insmod。
 */
#include <linux/clk.h>
#include <linux/io.h>
#include <linux/init.h>
#include <linux/kernel.h>
#include <linux/module.h>
#include <linux/platform_device.h>

#define PMU_GRF_BASE	0xfdc20000
#define IOMUX_PIN16_19	0x0010
#define PIN19_SHIFT	6

#define PWM_BASE	0xfe6e0000
#define REG_PERIOD	0x04
#define REG_DUTY	0x08
#define REG_CTRL	0x0c

#define CTRL_ENABLE		BIT(0)
#define CTRL_CONTINUOUS		BIT(1)
#define CTRL_DUTY_POSITIVE	BIT(3)
#define CTRL_LP_DISABLE		BIT(8)

#define PERIOD_TICKS	600	/* 24MHz / 600 = 40kHz */
#define DUTY_TICKS	483	/* 80.5% */

static void __iomem *pmu_grf;
static void __iomem *pwm;
static struct clk *clk_pwm;
static struct clk *clk_pclk;

static int __init e11_backlight_init(void)
{
	struct device *dev;
	u32 before, want, masked, after;

	dev = bus_find_device_by_name(&platform_bus_type, NULL, "fe6e0000.pwm");
	if (!dev) {
		pr_err("e11_backlight: fe6e0000.pwm not found\n");
		return 0;
	}

	/* ---- 1) 时钟 ---- */
	clk_pwm = clk_get(dev, "pwm");
	if (IS_ERR(clk_pwm)) {
		pr_err("e11_backlight: clk_get(pwm) failed\n");
		clk_pwm = NULL;
		return 0;
	}
	clk_pclk = clk_get(dev, "pclk");
	if (IS_ERR(clk_pclk))
		clk_pclk = NULL;

	if (clk_pclk)
		clk_prepare_enable(clk_pclk);
	clk_prepare_enable(clk_pwm);
	pr_info("e11_backlight: clocks enabled, rate=%lu\n",
		clk_get_rate(clk_pwm));

	/* ---- 2) IOMUX: pin19 -> PWM4 ---- */
	pmu_grf = ioremap(PMU_GRF_BASE, 0x100);
	if (!pmu_grf) {
		pr_err("e11_backlight: ioremap PMU_GRF failed\n");
		return 0;
	}
	before = readl(pmu_grf + IOMUX_PIN16_19);
	want = (before & ~(3u << PIN19_SHIFT)) | (1u << PIN19_SHIFT);
	masked = (want & 0xffff) | (0x00C0u << 16);	/* hiword 写掩码 */
	writel(masked, pmu_grf + IOMUX_PIN16_19);
	after = readl(pmu_grf + IOMUX_PIN16_19);
	pr_info("e11_backlight: PMU_GRF+0x010 0x%08x -> 0x%08x (pin19 mux=%u)\n",
		before, after, (after >> PIN19_SHIFT) & 3);

	/* ---- 3) PWM 寄存器 ---- */
	pwm = ioremap(PWM_BASE, 0x10);
	if (!pwm) {
		pr_err("e11_backlight: ioremap PWM failed\n");
		return 0;
	}
	writel(PERIOD_TICKS, pwm + REG_PERIOD);
	writel(DUTY_TICKS, pwm + REG_DUTY);
	writel(CTRL_ENABLE | CTRL_CONTINUOUS | CTRL_DUTY_POSITIVE |
	       CTRL_LP_DISABLE, pwm + REG_CTRL);
	pr_info("e11_backlight: pwm4 period=%u duty=%u ctrl=0x%08x\n",
		readl(pwm + REG_PERIOD), readl(pwm + REG_DUTY),
		readl(pwm + REG_CTRL));

	pr_info("e11_backlight: done\n");
	return 0;
}

static void __exit e11_backlight_exit(void)
{
	if (pwm)
		iounmap(pwm);
	if (pmu_grf)
		iounmap(pmu_grf);
	if (clk_pwm) {
		clk_disable_unprepare(clk_pwm);
		clk_put(clk_pwm);
	}
	if (clk_pclk) {
		clk_disable_unprepare(clk_pclk);
		clk_put(clk_pclk);
	}
	pr_info("e11_backlight: unloaded\n");
}

module_init(e11_backlight_init);
module_exit(e11_backlight_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("AIUniBOX E11 internal panel backlight (clock + iomux + pwm4)");
