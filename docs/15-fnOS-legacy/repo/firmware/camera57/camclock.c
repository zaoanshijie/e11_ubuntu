// SPDX-License-Identifier: GPL-2.0
#include <linux/module.h>
#include <linux/clk.h>
#include <linux/clk-provider.h>
#include <linux/of.h>
#include <linux/mfd/syscon.h>
#include <linux/regmap.h>
static struct clk *cam;
static struct regmap *grf;
static unsigned int saved;
static int __init clock_start(void)
{
 struct of_phandle_args spec={.args_count=1,.args={215}};
 int ret;
 if(!of_machine_is_compatible("rockchip,rk3566-box-demo"))return -ENODEV;
 grf=syscon_regmap_lookup_by_compatible("rockchip,rk3568-grf");
 if(IS_ERR(grf))return PTR_ERR(grf);
 ret=regmap_read(grf,0x64,&saved);
 if(ret || (saved&0xf000)>0x1000)return -EBUSY;
 spec.np=of_find_node_by_path("/clock-controller@fdd20000");
 if(!spec.np)return -ENODEV;
 cam=of_clk_get_from_provider(&spec);
 of_node_put(spec.np);
 if(IS_ERR(cam))return PTR_ERR(cam);
 if(clk_get_rate(cam)!=24000000){clk_put(cam);return -EINVAL;}
 ret=clk_prepare_enable(cam);
 if(ret){clk_put(cam);return ret;}
 ret=regmap_write(grf,0x64,0xf0001000);
 if(ret){clk_disable_unprepare(cam);clk_put(cam);}
 return ret;
}
static void __exit clock_stop(void){
 regmap_write(grf,0x64,0xf0000000|(saved&0xf000));
 clk_disable_unprepare(cam);clk_put(cam);
}
module_init(clock_start);
module_exit(clock_stop);
MODULE_DESCRIPTION("E11 temporary 24 MHz camera clock");
MODULE_LICENSE("GPL");

