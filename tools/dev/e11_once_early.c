// SPDX-License-Identifier: GPL-2.0
#include <linux/module.h>
#include <linux/reboot.h>
#include <linux/of_address.h>
#include <linux/io.h>
#include <linux/delay.h>
#include <linux/mfd/syscon.h>
#include <linux/regmap.h>

static void __iomem *cru;
static struct regmap *pmu;
static int once_restart(struct notifier_block *nb, unsigned long action, void *arg)
{
    unsigned int value;
    if (!arg || strcmp(arg, "e11-emmc") || regmap_read(pmu, 0x200, &value) || value != 0xe1100001)
        return NOTIFY_DONE;
    pr_emerg("E11-ONCE: verified request; RK3568 CRU restart\n");
    /* Same FST reset as Linux clk-rk3568.c + clk.c, after device shutdown. */
    writel(0xfdb9, cru + 0xd4);
    mdelay(100);
    return NOTIFY_DONE;
}
/* Run before RK809 DEV_RST; leave every other reboot untouched. */
static struct notifier_block handler = { .notifier_call = once_restart, .priority = SYS_OFF_PRIO_HIGH + 1 };
static int __init once_init(void)
{
    struct device_node *n;
    struct resource r;
    int ret;
    if (!of_machine_is_compatible("chinaunicom,aiunibox-e11")) return -ENODEV;
    pmu = syscon_regmap_lookup_by_compatible("rockchip,rk3568-pmugrf");
    if (IS_ERR(pmu)) return PTR_ERR(pmu);
    n = of_find_compatible_node(NULL, NULL, "rockchip,rk3568-cru");
    if (!n) return -ENODEV;
    ret = of_address_to_resource(n, 0, &r);
    of_node_put(n);
    if (ret || r.start != 0xfdd20000 || resource_size(&r) != 0x1000) return -ENODEV;
    cru = ioremap(r.start, resource_size(&r));
    if (!cru) return -ENOMEM;
    ret = register_restart_handler(&handler);
    if (ret) iounmap(cru);
    return ret;
}
static void __exit once_exit(void)
{
    unregister_restart_handler(&handler);
    iounmap(cru);
}
module_init(once_init);
module_exit(once_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("E11 lab: use RK3568 CRU restart for a verified e11-emmc request only");
