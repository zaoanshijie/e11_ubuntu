// SPDX-License-Identifier: GPL-2.0-only
// E11 lab only. Wire format from the archived camera57/pan57.c.
#include <linux/delay.h>
#include <linux/gpio/consumer.h>
#include <linux/module.h>
#include <linux/mutex.h>
#include <linux/spi/spi.h>

struct e11_pan {
	struct gpio_desc *enable;
	struct mutex lock;
	u16 tx, rx;
};

static int pan_read(struct spi_device *spi, u8 reg)
{
	struct e11_pan *pan = spi_get_drvdata(spi);
	struct spi_transfer xfer = {
		.tx_buf = &pan->tx,
		.rx_buf = &pan->rx,
		.len = sizeof(pan->tx),
	};
	int ret;

	pan->tx = reg << 8;
	ret = spi_sync_transfer(spi, &xfer, 1);
	return ret ? ret : pan->rx & 0xff;
}

/* Explicit one-shot check. Never power the motor during probe. */
static ssize_t check_store(struct device *dev, struct device_attribute *attr,
			   const char *buf, size_t count)
{
	struct spi_device *spi = to_spi_device(dev);
	struct e11_pan *pan = spi_get_drvdata(spi);
	static const u8 regs[] = { 0, 1, 31 };
	u8 sample[ARRAY_SIZE(regs)];
	int ret, off, i;

	if (!sysfs_streq(buf, "read"))
		return -EINVAL;
	if (!mutex_trylock(&pan->lock))
		return -EBUSY;
	ret = gpiod_set_value_cansleep(pan->enable, 1);
	if (ret)
		goto out;
	msleep(100);
	for (i = 0; i < ARRAY_SIZE(regs); i++) {
		ret = pan_read(spi, regs[i]);
		if (ret < 0)
			goto out;
		sample[i] = ret;
	}
	dev_info(dev, "registers 00/01/1f: %02x %02x %02x\n",
		 sample[0], sample[1], sample[2]);
	ret = 0;
out:
	off = gpiod_set_value_cansleep(pan->enable, 0);
	if (off)
		dev_err(dev, "failed to disable motor supply: %d\n", off);
	mutex_unlock(&pan->lock);
	if (off || ret)
		return off ? off : ret;
	return count;
}
static DEVICE_ATTR_WO(check);

static struct attribute *pan_attrs[] = {
	&dev_attr_check.attr,
	NULL,
};
ATTRIBUTE_GROUPS(pan);

static int pan_probe(struct spi_device *spi)
{
	struct e11_pan *pan;
	int ret;

	if (spi->mode || spi->max_speed_hz > 1000000)
		return -EINVAL;
	spi->bits_per_word = 16;
	ret = spi_setup(spi);
	if (ret)
		return ret;
	pan = devm_kzalloc(&spi->dev, sizeof(*pan), GFP_KERNEL);
	if (!pan)
		return -ENOMEM;
	pan->enable = devm_gpiod_get(&spi->dev, "enable", GPIOD_OUT_LOW);
	if (IS_ERR(pan->enable))
		return PTR_ERR(pan->enable);
	mutex_init(&pan->lock);
	spi_set_drvdata(spi, pan);
	return 0;
}

static const struct of_device_id pan_of[] = {
	{ .compatible = "tmi,tmi8150b" }, {}
};
MODULE_DEVICE_TABLE(of, pan_of);
static const struct spi_device_id pan_ids[] = {
	{ "tmi8150b" }, {}
};
MODULE_DEVICE_TABLE(spi, pan_ids);
static struct spi_driver pan_driver = {
	.driver = {
		.name = "e11-pan",
		.of_match_table = pan_of,
		.dev_groups = pan_groups,
	},
	.id_table = pan_ids,
	.probe = pan_probe,
};
module_spi_driver(pan_driver);
MODULE_DESCRIPTION("E11 TMI8150B lab diagnostics");
MODULE_LICENSE("GPL");
