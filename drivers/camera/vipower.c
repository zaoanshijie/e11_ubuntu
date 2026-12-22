// SPDX-License-Identifier: GPL-2.0
#include <linux/module.h>
#include <linux/platform_device.h>
#include <linux/pm_runtime.h>
#include <linux/of.h>
static int begin(struct platform_device *p)
{
 int r;
 pm_runtime_enable(&p->dev);
 r=pm_runtime_resume_and_get(&p->dev);
 if(r<0) pm_runtime_disable(&p->dev);
 return r;
}
static void end(struct platform_device *p)
{
 pm_runtime_put_sync(&p->dev);
 pm_runtime_disable(&p->dev);
}
static const struct of_device_id ids[]={{.compatible="e11,camera-test"},{}};
static struct platform_driver drv={.driver={.name="e11-vi-test",.of_match_table=ids},.probe=begin,.remove=end};
module_platform_driver(drv);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("E11 temporary VI domain reference");
