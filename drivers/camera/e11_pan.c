// SPDX-License-Identifier: GPL-2.0-only
// E11 lab only. Wire format from the archived camera57/pan57.c.
#include <linux/delay.h>
#include <linux/gpio/consumer.h>
#include <linux/module.h>
#include <linux/mutex.h>
#include <linux/spi/spi.h>
#include <linux/timer.h>

static bool allow_jog;
module_param(allow_jog, bool, 0400);
MODULE_PARM_DESC(allow_jog, "Enable supervised four-step tests only");

#define PAN_MAX_JOGS 5
#define PAN_CAL_SPAN 128
#define PAN_CAL_BUDGET 384
/* One-time continuation of a verified 64-jog traversal on the same boot. */
static int resume_left;
static bool resumed;
module_param(resume_left, int, 0400);
MODULE_PARM_DESC(resume_left, "Continue old span cap from left offset -64..-1, zero disables");
static bool calibration;
module_param(calibration, bool, 0400);
MODULE_PARM_DESC(calibration, "Exclusive manual endpoint calibration, requires allow_jog");
static unsigned int left_limit, right_limit;
module_param(left_limit, uint, 0400);
module_param(right_limit, uint, 0400);
MODULE_PARM_DESC(left_limit, "Allowed left jogs from observed start (0..5)");
MODULE_PARM_DESC(right_limit, "Allowed right jogs from observed start (0..5)");

struct e11_pan {
	struct gpio_desc *enable;
	struct mutex lock;
	spinlock_t gate;
	struct timer_list cutoff;
	atomic_t stopped;
	int offset;
	int low, high;
	bool marked_left, marked_right;
	unsigned int used;
	unsigned long next_jog;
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

/* Independent of the SPI bus, including a stalled synchronous transfer. */
static void pan_cut(struct e11_pan *pan)
{
	unsigned long flags;

	spin_lock_irqsave(&pan->gate, flags);
	atomic_set(&pan->stopped, 1);
	if (gpiod_set_value(pan->enable, 0))
		pr_err_ratelimited("e11-pan: emergency disable failed\n");
	spin_unlock_irqrestore(&pan->gate, flags);
}

static void pan_timeout(struct timer_list *timer)
{
	struct e11_pan *pan = timer_container_of(pan, timer, cutoff);

	pan_cut(pan);
}

static ssize_t stop_store(struct device *dev, struct device_attribute *attr,
			  const char *buf, size_t count)
{
	if (!sysfs_streq(buf, "stop"))
		return -EINVAL;
	pan_cut(dev_get_drvdata(dev));
	return count;
}
static DEVICE_ATTR_WO(stop);

/* Command accounting only. There is no mechanical position sensor. */
static ssize_t status_show(struct device *dev, struct device_attribute *attr,
			   char *buf)
{
	struct e11_pan *pan = dev_get_drvdata(dev);
	ssize_t len;

	if (!mutex_trylock(&pan->lock))
		return sysfs_emit(buf, "busy stopped=%d\n", atomic_read(&pan->stopped));
	len = sysfs_emit(buf, "idle enabled=%d stopped=%d offset=%d left=%u right=%u remaining=%u\n",
			 allow_jog && !calibration, atomic_read(&pan->stopped), pan->offset,
			 left_limit, right_limit, calibration ? 0 : PAN_MAX_JOGS - pan->used);
	mutex_unlock(&pan->lock);
	return len;
}
static DEVICE_ATTR_RO(status);

static ssize_t calibration_state_show(struct device *dev, struct device_attribute *attr,
				      char *buf)
{
	struct e11_pan *pan = dev_get_drvdata(dev);
	ssize_t len;

	if (!calibration)
		return -EPERM;
	if (!mutex_trylock(&pan->lock))
		return -EBUSY;
	len = sysfs_emit(buf, "offset=%d left=%d right=%d low=%d high=%d remaining=%u stopped=%d\n",
			 pan->offset, pan->marked_left, pan->marked_right, pan->low, pan->high,
			 PAN_CAL_BUDGET - pan->used, atomic_read(&pan->stopped));
	mutex_unlock(&pan->lock);
	return len;
}
static DEVICE_ATTR_RO(calibration_state);

static int pan_write(struct spi_device *spi, u8 reg, u8 val)
{
	struct e11_pan *pan = spi_get_drvdata(spi);

	if (atomic_read(&pan->stopped))
		return -ECANCELED;
	pan->tx = ((reg | 0x80) << 8) | val;
	return spi_write(spi, &pan->tx, sizeof(pan->tx));
}

static int pan_jog(struct spi_device *spi, bool left)
{
	struct e11_pan *pan = spi_get_drvdata(spi);
	/* Signed 13-bit relative count. No continuous mode or homing. */
	const u16 steps = left ? 4 : 8192 - 4;
	const u8 setup[][2] = {
		{2, 3}, {2, 0x8b}, {31, 2},
	};
	const u8 move[][2] = {
		{31, 3}, {6, 6}, {0x16, 6}, {5, left ? 0x75 : 0x7a},
		{2, 0x8b}, {4, 7}, {11, steps & 0xff}, {12, steps >> 8},
		{10, 0}, {15, 0},
	};
	int ret, i, hi, lo;

	for (i = 0; i < ARRAY_SIZE(setup); i++) {
		ret = pan_write(spi, setup[i][0], setup[i][1]);
		if (ret)
			return ret;
	}
	if (pan_read(spi, 31) != 2)
		return -EIO;
	for (i = 0; i < ARRAY_SIZE(move); i++) {
		ret = pan_write(spi, move[i][0], move[i][1]);
		if (ret)
			return ret;
	}
	if (pan_read(spi, 11) != (steps & 0xff) ||
	    pan_read(spi, 12) != (steps >> 8))
		return -EIO;
	ret = pan_write(spi, 4, 0x87);
	if (ret)
		return ret;
	msleep(650);
	ret = pan_write(spi, 4, 7);
	if (ret)
		return ret;
	hi = pan_read(spi, 9);
	lo = pan_read(spi, 8);
	if (hi < 0 || lo < 0 || atomic_read(&pan->stopped))
		return -EIO;
	dev_info(&spi->dev, "%s4 stopped, count=%02x %02x\n",
		 left ? "left" : "right", hi, lo);
	return 0;
}

/* Explicit one-shot check. Never power the motor during probe. */
static ssize_t check_store(struct device *dev, struct device_attribute *attr,
			   const char *buf, size_t count)
{
	struct spi_device *spi = to_spi_device(dev);
	struct e11_pan *pan = spi_get_drvdata(spi);
	static const u8 regs[] = { 0, 1, 31 };
	u8 sample[ARRAY_SIZE(regs)];
	bool left = sysfs_streq(buf, calibration ? "cal-left4" : "left4");
	bool jog = left || sysfs_streq(buf, calibration ? "cal-right4" : "right4");
	bool mark_left = calibration && sysfs_streq(buf, "mark-left");
	bool mark_right = calibration && sysfs_streq(buf, "mark-right");
	unsigned long flags;
	int ret, off, i;

	if (jog && !allow_jog)
		return -EPERM;
	if (!jog && !mark_left && !mark_right && !sysfs_streq(buf, "read"))
		return -EINVAL;
	if (!mutex_trylock(&pan->lock))
		return -EBUSY;
	if (atomic_read(&pan->stopped)) {
		ret = -ECANCELED;
		goto unlock;
	}
	if (mark_left || mark_right) {
		int span = mark_left ? pan->high - pan->offset : pan->offset - pan->low;

		ret = -ERANGE;
		if ((mark_left && pan->marked_left) || (mark_right && pan->marked_right))
			goto unlock;
		if ((pan->marked_left || pan->marked_right) &&
		    (span < 4 || span > PAN_CAL_SPAN))
			goto unlock;
		if (mark_left) {
			pan->low = pan->offset;
			pan->marked_left = true;
		} else {
			pan->high = pan->offset;
			pan->marked_right = true;
		}
		ret = 0;
		goto unlock;
	}
	if (jog) {
		int target = pan->offset + (left ? -1 : 1);

		if (calibration) {
			/* Before the second mark, only traverse away from the first. */
			ret = -ERANGE;
			if (pan->used >= PAN_CAL_BUDGET ||
			    target < -PAN_CAL_SPAN || target > PAN_CAL_SPAN ||
			    (pan->marked_left &&
			     (target <= pan->low || target - pan->low > PAN_CAL_SPAN)) ||
			    (pan->marked_right &&
			     (target >= pan->high || pan->high - target > PAN_CAL_SPAN)) ||
			    (pan->marked_left != pan->marked_right && left == pan->marked_left))
				goto unlock;
		} else if (target < -(int)left_limit || target > (int)right_limit ||
			   pan->used >= PAN_MAX_JOGS) {
			ret = -ERANGE;
			goto unlock;
		}
		if (pan->used && time_before(jiffies, pan->next_jog)) {
			ret = -EAGAIN;
			goto unlock;
		}
	}
	spin_lock_irqsave(&pan->gate, flags);
	if (atomic_read(&pan->stopped)) {
		spin_unlock_irqrestore(&pan->gate, flags);
		ret = -ECANCELED;
		goto unlock;
	}
	mod_timer(&pan->cutoff, jiffies + msecs_to_jiffies(1000));
	ret = gpiod_set_value(pan->enable, 1);
	spin_unlock_irqrestore(&pan->gate, flags);
	if (ret)
		goto out;
	if (atomic_read(&pan->stopped))
		goto out;
	msleep(100);
	if (atomic_read(&pan->stopped))
		goto out;
	for (i = 0; i < ARRAY_SIZE(regs); i++) {
		ret = pan_read(spi, regs[i]);
		if (ret < 0)
			goto out;
		sample[i] = ret;
	}
	dev_info(dev, "registers 00/01/1f: %02x %02x %02x\n",
		 sample[0], sample[1], sample[2]);
	ret = sample[0] == 0x81 && sample[1] == 0x50 ? 0 : -ENODEV;
	if (!ret && jog)
		ret = pan_jog(spi, left);
out:
	off = gpiod_set_value_cansleep(pan->enable, 0);
	timer_delete_sync(&pan->cutoff);
	if (!ret && atomic_read(&pan->stopped))
		ret = -ECANCELED;
	if (off)
		dev_err(dev, "failed to disable motor supply: %d\n", off);
	if (off || ret) {
		/* The move may have partially completed. Never retry implicitly. */
		pan_cut(pan);
		if (off)
			ret = off;
	} else if (jog) {
		pan->offset += left ? -1 : 1;
		pan->used++;
		pan->next_jog = jiffies + msecs_to_jiffies(200);
	}
unlock:
	mutex_unlock(&pan->lock);
	if (ret)
		return ret;
	return count;
}
static DEVICE_ATTR_WO(check);

static struct attribute *pan_attrs[] = {
	&dev_attr_check.attr,
	&dev_attr_stop.attr,
	&dev_attr_status.attr,
	&dev_attr_calibration_state.attr,
	NULL,
};
ATTRIBUTE_GROUPS(pan);

static int pan_probe(struct spi_device *spi)
{
	struct e11_pan *pan;
	int ret;

	if (spi->mode || spi->max_speed_hz > 1000000 ||
	    resume_left > 0 || resume_left < -64 || (resume_left && !calibration) ||
	    (calibration && (!allow_jog || left_limit || right_limit)) ||
	    left_limit > PAN_MAX_JOGS || right_limit > PAN_MAX_JOGS)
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
	if (gpiod_cansleep(pan->enable))
		return -EOPNOTSUPP;
	timer_setup(&pan->cutoff, pan_timeout, 0);
	mutex_init(&pan->lock);
	spin_lock_init(&pan->gate);
	if (resume_left) {
		if (resumed)
			return -ESTALE;
		resumed = true;
		pan->marked_left = true;
		pan->low = resume_left;
		pan->offset = resume_left + 64;
		/* Reserve the entire previous session budget conservatively. */
		pan->used = 192;
	}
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
