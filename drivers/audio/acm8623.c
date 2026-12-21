// SPDX-License-Identifier: GPL-2.0
/*
 * ACM8623 极简 ASoC codec 驱动（out-of-tree，为 E11 / fnOS 6.18 写）
 *
 * ACM8623 是 ACME 的 2x14W 立体声数字输入 Class-D 功放：
 *   - I2S / Left-justified / Right-justified / TDM 输入，3 线数字接口，不需要 MCLK
 *   - 采样率 32k / 44.1k / 48k
 *   - I2C 控制，4 个可选地址（本板用 0x0c）
 *
 * 公开渠道找不到这颗芯片的 Linux 驱动，所以这里只做「最小可用」：
 *   - 注册一个 I2C driver 匹配 "acme,acm8623"
 *   - 注册一个 ASoC component + DAI（I2S，32k/44.1k/48k，S16/S24/S32）
 *   - 管理 pwdn-gpios / power-gpios 电源脚
 *   - 【不写任何寄存器】，保留芯片上电默认状态
 *
 * 为什么敢不写寄存器：
 *   实测这台机器上芯片上电后寄存器已可读（0x05=0x12 0x06=0xf0 0x07=0x02
 *   0x0a=0x29 0x0b=0x2b 0x0c=0xff 0x0d=0xff 0x0f=0xcf 0x10=0xcf 0x11=0xc3
 *   0x13=0x40 0x15=0x26 0x30=0x70），说明它已经完成了上电自检并进入默认工作态。
 *   规格书写明默认支持 I2S 格式和 32k/44.1k/48k 采样率。
 *
 * 电源脚极性（实测得出，和 DT 里的 active-high 标志一致）：
 *   pwdn  = 1 -> 芯片应答 I2C（工作）；= 0 -> I2C 完全无响应（关断）
 *   power = 对 I2C 应答无影响
 *
 * 如果后面拿到 datasheet，可以在 acm8623_init_regs() 里补寄存器初始化。
 */

#include <linux/i2c.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/gpio/consumer.h>
#include <linux/delay.h>
#include <linux/regmap.h>
#include <sound/pcm.h>
#include <sound/pcm_params.h>
#include <sound/soc.h>
#include <sound/tlv.h>

#define ACM8623_DRV_NAME	"acm8623"

/* 上电等待：规格书要求 I2C 通信前留够时间 */
#define ACM8623_PWR_ON_DELAY_MS	20
#define ACM8623_PWR_OFF_DELAY_MS	5

/* ------------------------------------------------------------ 寄存器
 * 寄存器表来自 ACME ACM8625P Datasheet V1.0 第 13 章。
 * ACM8623 和 ACM8625P 是同一系列，实测复位值完全吻合
 * （0x05=0x12 / 0x06=0xF0 / 0x07=0x02 / 0x0A=0x29 / 0x0B=0x2B /
 *   0x0C=0xFF / 0x0D=0xFF），寄存器表通用。
 *
 * 注意：0x00 是页选择寄存器（写 0x00 选 page0，写 0x01 选 page1）。
 */
#define ACM8623_REG_PAGE		0x00
#define ACM8623_REG_AMP_CTRL1		0x01
#define ACM8623_REG_AMP_CTRL2		0x02	/* ANA_GAIN, 0dB = 00000 */
#define ACM8623_REG_AMP_CTRL3		0x03
#define ACM8623_REG_STATE_CTRL		0x04
#define ACM8623_REG_I2S_FMT1		0x07
#define ACM8623_REG_VOL_L		0x0F	/* 0xD0 = 0dB, 0xFF = +24dB */
#define ACM8623_REG_VOL_R		0x10
#define ACM8623_REG_CLK_RPT1		0x12	/* BCLK_RATIO_HIGH / FS_DET */
#define ACM8623_REG_CLK_RPT2		0x13	/* BCLK_RATIO */
#define ACM8623_REG_STATE_RPT		0x16	/* 00=DigitalOff 11=Play */
#define ACM8623_REG_FAULT1		0x17
#define ACM8623_REG_FAULT2		0x18	/* bit2 = CLK_FAULT */
#define ACM8623_REG_FAULT3		0x19

/* STATE_CTRL (0x04) 位定义 */
#define ACM8623_STATE_RST_REG		BIT(7)
#define ACM8623_STATE_RST_MOD		BIT(6)
#define ACM8623_STATE_CH_L_HIZ		BIT(5)
#define ACM8623_STATE_CH_R_HIZ		BIT(4)
#define ACM8623_STATE_MUTE_L		BIT(3)
#define ACM8623_STATE_MUTE_R		BIT(2)
#define ACM8623_STATE_CTRL_MASK		GENMASK(1, 0)
#define ACM8623_STATE_DIGITAL_OFF	0x00
#define ACM8623_STATE_ANALOG_OFF	0x01
#define ACM8623_STATE_DRIVER_OFF	0x02
#define ACM8623_STATE_PLAY		0x03	/* 11b = Play */

/*
 * 音量寄存器 0x0F / 0x10：
 *   0x00 = -104dB, 0xD0 = 0dB, 0xFF = +24dB，步进 0.5dB。
 * 芯片上电默认是 0xD0（0dB），实测在这台机器上响得刺耳。
 * 先后试过 -24dB（还是偏大）、-40dB（用户确认合适），
 * 所以驱动里默认设成 -40dB（0xD0 - 80 = 0x80），之后可用
 * alsamixer / amixer 随时调。
 */
#define ACM8623_VOL_0DB		0xD0
#define ACM8623_VOL_STEP_PER_DB		2	/* 0.5dB/步 -> 2 步/dB */
#define ACM8623_VOL_DEFAULT_DB		(-40)
#define ACM8623_VOL_DEFAULT		(ACM8623_VOL_0DB + \
					 ACM8623_VOL_DEFAULT_DB * ACM8623_VOL_STEP_PER_DB)

/* ALSA 控件用的 dB 范围 */
#define ACM8623_VOL_MIN_DB		(-104)
#define ACM8623_VOL_MAX_DB		(24)

struct acm8623 {
	struct regmap *regmap;
	struct gpio_desc *pwdn_gpio;
	struct gpio_desc *power_gpio;
};

/* ------------------------------------------------------------------ DAI */

static int acm8623_hw_params(struct snd_pcm_substream *substream,
			     struct snd_pcm_hw_params *params,
			     struct snd_soc_dai *dai)
{
	struct acm8623 *priv = snd_soc_component_get_drvdata(dai->component);
	int ret;

	if (!priv || !priv->regmap)
		return 0;

	/*
	 * 每次开流都重新确认一遍处于 Play 状态。
	 * 芯片复位值是 Digital Off（0x04 = 0x00），不写这个寄存器就永远没声音：
	 * I2S 数据能进来（实测 0x13 BCLK_RATIO=0x40 正常、0x17~19 无故障），
	 * 但数字部分不处理 -> 完全静音。
	 */
	ret = regmap_write(priv->regmap, ACM8623_REG_PAGE, 0x00);
	if (ret)
		return ret;
	ret = regmap_update_bits(priv->regmap, ACM8623_REG_STATE_CTRL,
				 ACM8623_STATE_CTRL_MASK, ACM8623_STATE_PLAY);
	if (ret)
		return ret;

	/*
	 * 状态机是 Digital Off -> Analog off -> Driver Off -> Play 逐级过渡，
	 * 而且没有 I2S 时钟时到不了 Play（会报 CLK_FAULT）。
	 * 所以这里等一下再回读，确认真的进了 Play。
	 */
	msleep(50);

	{
		unsigned int st = 0, f2 = 0, r1 = 0, r2 = 0;

		regmap_read(priv->regmap, ACM8623_REG_STATE_RPT, &st);
		regmap_read(priv->regmap, ACM8623_REG_FAULT2, &f2);
		regmap_read(priv->regmap, ACM8623_REG_CLK_RPT1, &r1);
		regmap_read(priv->regmap, ACM8623_REG_CLK_RPT2, &r2);

		dev_info(dai->dev,
			 "stream started: STATE_RPT=0x%02x(%s) FAULT2=0x%02x FS_DET=%u BCLK_RATIO=%u\n",
			 st,
			 (st & ACM8623_STATE_CTRL_MASK) == ACM8623_STATE_PLAY ? "Play" :
			 (st & ACM8623_STATE_CTRL_MASK) == ACM8623_STATE_ANALOG_OFF ? "Analog off" :
			 (st & ACM8623_STATE_CTRL_MASK) == ACM8623_STATE_DRIVER_OFF ? "Driver off" :
			 "Digital off",
			 f2, r1 & 0x0f, r2);
	}
	return 0;
}

static int acm8623_startup(struct snd_pcm_substream *substream,
			   struct snd_soc_dai *dai)
{
	return 0;
}

static void acm8623_shutdown(struct snd_pcm_substream *substream,
			     struct snd_soc_dai *dai)
{
}

static const struct snd_soc_dai_ops acm8623_dai_ops = {
	.startup	= acm8623_startup,
	.hw_params	= acm8623_hw_params,
	.shutdown	= acm8623_shutdown,
};

static struct snd_soc_dai_driver acm8623_dai = {
	.name		= "acm8623-hifi",
	.playback	= {
		.stream_name	= "Playback",
		.channels_min	= 1,
		.channels_max	= 2,
		.rates		= SNDRV_PCM_RATE_32000 |
				  SNDRV_PCM_RATE_44100 |
				  SNDRV_PCM_RATE_48000,
		.formats	= SNDRV_PCM_FMTBIT_S16_LE |
				  SNDRV_PCM_FMTBIT_S24_LE |
				  SNDRV_PCM_FMTBIT_S32_LE,
	},
	.capture	= {
		/* SDOUT 只用于 AEC / sub 通道输出，这里不提供采集 */
		.stream_name	= "Capture",
		.channels_min	= 1,
		.channels_max	= 2,
		.rates		= SNDRV_PCM_RATE_32000 |
				  SNDRV_PCM_RATE_44100 |
				  SNDRV_PCM_RATE_48000,
		.formats	= SNDRV_PCM_FMTBIT_S16_LE |
				  SNDRV_PCM_FMTBIT_S24_LE |
				  SNDRV_PCM_FMTBIT_S32_LE,
	},
	.ops		= &acm8623_dai_ops,
};

/* ------------------------------------------------------------------ DAPM */
/*
 * 极简 DAPM：只有一个 DAC widget 和一个输出 widget，
 * 不声明任何 mixer 控件（因为我们不碰寄存器）。
 * 这样 simple-audio-card 能正常建立通路，音量只能靠芯片默认值。
 */

static const struct snd_soc_dapm_widget acm8623_dapm_widgets[] = {
	SND_SOC_DAPM_DAC("DAC", NULL, SND_SOC_NOPM, 0, 0),
	SND_SOC_DAPM_OUTPUT("OUTL"),
	SND_SOC_DAPM_OUTPUT("OUTR"),
};

static const struct snd_soc_dapm_route acm8623_dapm_routes[] = {
	{ "OUTL", NULL, "DAC" },
	{ "OUTR", NULL, "DAC" },
};

/* ------------------------------------------------------------------ 音量控件 */

static int acm8623_vol_get(struct snd_kcontrol *kcontrol,
			   struct snd_ctl_elem_value *ucontrol)
{
	struct snd_soc_component *component =
		snd_soc_kcontrol_component(kcontrol);
	struct acm8623 *priv = snd_soc_component_get_drvdata(component);
	/*
	 * SOC_SINGLE_EXT_TLV 的 private_value 不是裸寄存器号，
	 * 而是指向 struct soc_mixer_control 的指针（reg/rshift/max/invert）。
	 */
	struct soc_mixer_control *mc =
		(struct soc_mixer_control *)kcontrol->private_value;
	unsigned int v = 0;

	if (!priv || !priv->regmap)
		return -EIO;
	if (regmap_read(priv->regmap, mc->reg, &v))
		return -EIO;

	ucontrol->value.integer.value[0] = v;
	return 0;
}

static int acm8623_vol_put(struct snd_kcontrol *kcontrol,
			   struct snd_ctl_elem_value *ucontrol)
{
	struct snd_soc_component *component =
		snd_soc_kcontrol_component(kcontrol);
	struct acm8623 *priv = snd_soc_component_get_drvdata(component);
	struct soc_mixer_control *mc =
		(struct soc_mixer_control *)kcontrol->private_value;
	long v = ucontrol->value.integer.value[0];

	if (!priv || !priv->regmap)
		return -EIO;
	if (v < 0)
		v = 0;
	if (v > mc->max)
		v = mc->max;

	return regmap_write(priv->regmap, mc->reg, (unsigned int)v);
}

static const DECLARE_TLV_DB_SCALE(acm8623_vol_tlv,
				  ACM8623_VOL_MIN_DB * 100, 50, 0);

static const struct snd_kcontrol_new acm8623_snd_controls[] = {
	SOC_SINGLE_EXT_TLV("Playback Volume Left", ACM8623_REG_VOL_L,
			   0, 0xFF, 0,
			   acm8623_vol_get, acm8623_vol_put,
			   acm8623_vol_tlv),
	SOC_SINGLE_EXT_TLV("Playback Volume Right", ACM8623_REG_VOL_R,
			   0, 0xFF, 0,
			   acm8623_vol_get, acm8623_vol_put,
			   acm8623_vol_tlv),
};

static int acm8623_component_probe(struct snd_soc_component *component)
{
	/*
	 * 必须在这里把 priv 挂到 component 上，否则
	 * snd_soc_component_get_drvdata() 返回 NULL，
	 * ALSA 控件读写会返回 -EIO，hw_params 也拿不到 regmap。
	 */
	struct i2c_client *client = to_i2c_client(component->dev);
	struct acm8623 *priv = i2c_get_clientdata(client);

	snd_soc_component_set_drvdata(component, priv);
	return 0;
}

static const struct snd_soc_component_driver acm8623_component_driver = {
	.probe			= acm8623_component_probe,
	.controls		= acm8623_snd_controls,
	.num_controls		= ARRAY_SIZE(acm8623_snd_controls),
	.dapm_widgets		= acm8623_dapm_widgets,
	.num_dapm_widgets	= ARRAY_SIZE(acm8623_dapm_widgets),
	.dapm_routes		= acm8623_dapm_routes,
	.num_dapm_routes	= ARRAY_SIZE(acm8623_dapm_routes),
	.endianness		= 1,
};

/* ------------------------------------------------------------------ 电源 */

static int acm8623_power_on(struct acm8623 *priv, struct device *dev)
{
	if (!IS_ERR_OR_NULL(priv->power_gpio)) {
		gpiod_set_value_cansleep(priv->power_gpio, 1);
		msleep(ACM8623_PWR_ON_DELAY_MS);
	}
	if (!IS_ERR_OR_NULL(priv->pwdn_gpio)) {
		/* 实测：pwdn=1 芯片才应答 I2C */
		gpiod_set_value_cansleep(priv->pwdn_gpio, 1);
		msleep(ACM8623_PWR_ON_DELAY_MS);
	}
	return 0;
}

static int acm8623_power_off(struct acm8623 *priv, struct device *dev)
{
	/* 先回 Digital Off，避免拔电时爆音 */
	if (priv->regmap)
		regmap_update_bits(priv->regmap, ACM8623_REG_STATE_CTRL,
				   ACM8623_STATE_CTRL_MASK,
				   ACM8623_STATE_DIGITAL_OFF);

	if (!IS_ERR_OR_NULL(priv->pwdn_gpio)) {
		gpiod_set_value_cansleep(priv->pwdn_gpio, 0);
		msleep(ACM8623_PWR_OFF_DELAY_MS);
	}
	if (!IS_ERR_OR_NULL(priv->power_gpio))
		gpiod_set_value_cansleep(priv->power_gpio, 0);
	return 0;
}

/* 打印芯片状态，方便排查 */
static void acm8623_dump_state(struct acm8623 *priv, struct device *dev)
{
	unsigned int v;

	if (!priv->regmap)
		return;

	if (regmap_read(priv->regmap, ACM8623_REG_STATE_RPT, &v) == 0)
		dev_info(dev, "STATE_RPT = 0x%02x (%s)\n", v,
			 (v & ACM8623_STATE_CTRL_MASK) == ACM8623_STATE_PLAY ? "Play" :
			 (v & ACM8623_STATE_CTRL_MASK) == ACM8623_STATE_ANALOG_OFF ? "Analog off" :
			 (v & ACM8623_STATE_CTRL_MASK) == ACM8623_STATE_DRIVER_OFF ? "Driver off" :
			 "Digital off");
	if (regmap_read(priv->regmap, ACM8623_REG_CLK_RPT2, &v) == 0)
		dev_info(dev, "BCLK_RATIO = %u\n", v);
	if (regmap_read(priv->regmap, ACM8623_REG_CLK_RPT1, &v) == 0)
		dev_info(dev, "CLK_RPT1 = 0x%02x (FS_DET=%u)\n", v, v & 0x0f);
	if (regmap_read(priv->regmap, ACM8623_REG_FAULT1, &v) == 0 && v)
		dev_warn(dev, "FAULT1 = 0x%02x\n", v);
	if (regmap_read(priv->regmap, ACM8623_REG_FAULT2, &v) == 0 && v)
		dev_warn(dev, "FAULT2 = 0x%02x\n", v);
	if (regmap_read(priv->regmap, ACM8623_REG_FAULT3, &v) == 0 && v)
		dev_warn(dev, "FAULT3 = 0x%02x\n", v);
}

/* ------------------------------------------------------------------ probe */

static const struct regmap_config acm8623_regmap_config = {
	.reg_bits	= 8,
	.val_bits	= 8,
	.max_register	= 0xff,
};

static int acm8623_probe(struct i2c_client *client)
{
	struct device *dev = &client->dev;
	struct acm8623 *priv;
	int ret;

	priv = devm_kzalloc(dev, sizeof(*priv), GFP_KERNEL);
	if (!priv)
		return -ENOMEM;

	priv->regmap = devm_regmap_init_i2c(client, &acm8623_regmap_config);
	if (IS_ERR(priv->regmap)) {
		/* regmap 只是备着写寄存器用，失败不影响出声 */
		dev_warn(dev, "regmap init failed (%ld), 继续不写寄存器\n",
			 PTR_ERR(priv->regmap));
		priv->regmap = NULL;
	}

	/*
	 * 电源脚：DT 里是 <&gpio0 17 0> / <&gpio0 23 0>（active-high）。
	 * 用 GPIOD_OUT_LOW 先拉到「关」，然后 power_on() 拉起来，
	 * 这样 probe 顺序不会让芯片半开着。
	 */
	priv->pwdn_gpio = devm_gpiod_get_optional(dev, "pwdn", GPIOD_OUT_LOW);
	if (IS_ERR(priv->pwdn_gpio)) {
		dev_err(dev, "get pwdn-gpios failed: %ld\n", PTR_ERR(priv->pwdn_gpio));
		return PTR_ERR(priv->pwdn_gpio);
	}
	priv->power_gpio = devm_gpiod_get_optional(dev, "power", GPIOD_OUT_LOW);
	if (IS_ERR(priv->power_gpio)) {
		dev_err(dev, "get power-gpios failed: %ld\n", PTR_ERR(priv->power_gpio));
		return PTR_ERR(priv->power_gpio);
	}

	ret = acm8623_power_on(priv, dev);
	if (ret)
		return ret;

	/* 读一下确认芯片真的在（不匹配也不失败，只记日志） */
	if (priv->regmap) {
		unsigned int v = 0;
		int r = regmap_read(priv->regmap, 0x05, &v);
		if (r == 0)
			dev_info(dev, "ACM8623 alive, reg 0x05 = 0x%02x\n", v);
		else
			dev_warn(dev, "ACM8623 reg read failed: %d\n", r);

		/*
		 * 关键：把芯片从 Digital Off 切到 Play。
		 * 复位值 0x04 = 0x00（CTRL_STATE=00=Digital Off），
		 * 不写这个寄存器芯片就不处理 I2S 数据 -> 完全没声音。
		 */
		ret = regmap_write(priv->regmap, ACM8623_REG_PAGE, 0x00);
		if (ret == 0)
			ret = regmap_update_bits(priv->regmap,
						 ACM8623_REG_STATE_CTRL,
						 ACM8623_STATE_CTRL_MASK,
						 ACM8623_STATE_PLAY);
		if (ret)
			dev_warn(dev, "failed to enter Play state: %d\n", ret);

		/*
		 * 降默认音量：芯片上电是 0dB（0xD0），这台机器上响得刺耳。
		 * 设成 -24dB（0xA0），之后可以用 alsamixer / amixer 调。
		 */
		regmap_write(priv->regmap, ACM8623_REG_VOL_L, ACM8623_VOL_DEFAULT);
		regmap_write(priv->regmap, ACM8623_REG_VOL_R, ACM8623_VOL_DEFAULT);
		{
			unsigned int vl = 0, vr = 0;

			regmap_read(priv->regmap, ACM8623_REG_VOL_L, &vl);
			regmap_read(priv->regmap, ACM8623_REG_VOL_R, &vr);
			dev_info(dev, "volume set to 0x%02x/0x%02x (%d dB)\n",
				 vl, vr, ACM8623_VOL_DEFAULT_DB);
		}

		acm8623_dump_state(priv, dev);
	}

	i2c_set_clientdata(client, priv);

	ret = devm_snd_soc_register_component(dev,
					      &acm8623_component_driver,
					      &acm8623_dai, 1);
	if (ret) {
		dev_err(dev, "register component failed: %d\n", ret);
		acm8623_power_off(priv, dev);
		return ret;
	}

	dev_info(dev, "ACM8623 registered (Play state enabled)\n");
	return 0;
}

static void acm8623_remove(struct i2c_client *client)
{
	struct acm8623 *priv = i2c_get_clientdata(client);

	if (priv)
		acm8623_power_off(priv, &client->dev);
}

static const struct i2c_device_id acm8623_i2c_id[] = {
	{ "acm8623", 0 },
	{ }
};
MODULE_DEVICE_TABLE(i2c, acm8623_i2c_id);

static const struct of_device_id acm8623_of_match[] = {
	{ .compatible = "acme,acm8623" },
	{ }
};
MODULE_DEVICE_TABLE(of, acm8623_of_match);

static struct i2c_driver acm8623_i2c_driver = {
	.driver = {
		.name		= ACM8623_DRV_NAME,
		.of_match_table = acm8623_of_match,
	},
	.probe		= acm8623_probe,
	.remove		= acm8623_remove,
	.id_table	= acm8623_i2c_id,
};
module_i2c_driver(acm8623_i2c_driver);

MODULE_DESCRIPTION("Minimal ASoC codec driver for ACME ACM8623 Class-D amplifier");
MODULE_AUTHOR("ported for AIUniBOX-E11 / fnOS");
MODULE_LICENSE("GPL");
