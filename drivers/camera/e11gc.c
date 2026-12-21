// SPDX-License-Identifier: GPL-2.0
#include <linux/module.h>
#include <linux/platform_device.h>
#include <linux/pm_runtime.h>
#include <linux/of.h>
#include <linux/clk.h>
#include <linux/clk-provider.h>
#include <linux/gpio.h>
#include <linux/i2c.h>
#include <linux/delay.h>
#include <media/v4l2-subdev.h>
#include <media/v4l2-ctrls.h>
#include <media/v4l2-async.h>
static struct v4l2_subdev sub;
static struct v4l2_ctrl_handler ctrls;
static struct media_pad pad;
static struct i2c_client *client;
static struct clk *clk;
static const s64 freq[]={300000000};
static const struct {u16 a;u8 v;} regs[]={
#include "regs.h"
};
static int wr(u16 a,u8 v){
 u8 b[]={a>>8,a,v};
 int r=i2c_master_send(client,b,3);
 return r==3?0:r<0?r:-EIO;
}
static int rd(u16 a){
 u8 b[]={a>>8,a},v;
 struct i2c_msg msgs[]={{0x37,0,2,b},{0x37,I2C_M_RD,1,&v}};
 int r=i2c_transfer(client->adapter,msgs,2);
 return r==2?v:-EIO;
}
static void gc_down(void){
 gpio_set_value(120,0);
 clk_disable_unprepare(clk);
 gpio_set_value(121,0);
 pm_runtime_put_sync(sub.dev);
}
static int gc_up(void){
 int r=pm_runtime_resume_and_get(sub.dev);
 if(r<0)return r;
 gpio_set_value(121,1);usleep_range(150,250);
 gpio_set_value(120,1);usleep_range(150,250);
 r=clk_prepare_enable(clk);
 if(r){gpio_set_value(120,0);gpio_set_value(121,0);pm_runtime_put_sync(sub.dev);return r;}
 usleep_range(6000,8000);
 if(rd(0x3f0)!=0x20||rd(0x3f1)!=0x83){gc_down();return -ENODEV;}
 return 0;
}
static unsigned int gain=8,exposure=900;
module_param(gain,uint,0644);
module_param(exposure,uint,0644);
static int settings(void){
 unsigned int g=READ_ONCE(gain),e=clamp_t(unsigned int,READ_ONCE(exposure),2,1110);
 u8 code=g>=8?0x44:g>=4?4:g>=2?2:0;
 u8 mult=g>=8?8:g>=4?4:g>=2?2:1;
 int r=wr(0xd0,code);
 r|=wr(0x31d,0x2e);r|=wr(0xdc1,0);r|=wr(0x31d,0x28);
 r|=wr(0xb8,mult);r|=wr(0xb9,0);r|=wr(0x155,3);
 for(int i=0;i<8;i++)r|=wr(0x410+i,i<4?0x11:0x6f);
 r|=wr(0xd03,e>>8);r|=wr(0xd04,e);
 return r?-EIO:0;
}
static int stream(struct v4l2_subdev *sd,int on){
 int r;
 if(!on){wr(0x23e,0);gc_down();return 0;}
 r=gc_up();if(r)return r;
 for(int i=0;i<ARRAY_SIZE(regs);i++){
  r=wr(regs[i].a,regs[i].v);if(r)goto fail;
 }
 r=settings();if(r)goto fail; r=wr(0x23e,0x99);
 if(!r)return 0;
fail:gc_down();return r;
}
static int fmt(struct v4l2_subdev *sd,struct v4l2_subdev_state *s,struct v4l2_subdev_format *f){
 f->format=(struct v4l2_mbus_framefmt){.width=1920,.height=1080,.code=MEDIA_BUS_FMT_SRGGB10_1X10,.field=V4L2_FIELD_NONE,.colorspace=V4L2_COLORSPACE_RAW};
 return 0;
}
static int desc(struct v4l2_subdev *sd,unsigned int p,struct v4l2_mbus_frame_desc *d){
 d->type=V4L2_MBUS_FRAME_DESC_TYPE_CSI2;d->num_entries=1;
 d->entry[0].pixelcode=MEDIA_BUS_FMT_SRGGB10_1X10;d->entry[0].bus.csi2.vc=0;d->entry[0].bus.csi2.dt=0x2b;return 0;
}
static const struct v4l2_subdev_video_ops video={.s_stream=stream};
static const struct v4l2_subdev_pad_ops pads={.get_fmt=fmt,.set_fmt=fmt,.get_frame_desc=desc};
static const struct v4l2_subdev_ops ops={.video=&video,.pad=&pads};
static int begin(struct platform_device *p){
 struct device *dev=&p->dev;
 struct of_phandle_args spec={.args_count=1,.args={215}};
 struct i2c_adapter *ad;
 int r;
 if(!of_machine_is_compatible("rockchip,rk3566-box-demo"))return -ENODEV;
 r=devm_gpio_request_one(dev,120,GPIOF_OUT_INIT_LOW,"gc-pwdn");if(r)return r;
 r=devm_gpio_request_one(dev,121,GPIOF_OUT_INIT_LOW,"gc-avdd");if(r)return r;
 ad=i2c_get_adapter(2);if(!ad)return -EPROBE_DEFER;
 client=devm_i2c_new_dummy_device(dev,ad,0x37);i2c_put_adapter(ad);
 if(IS_ERR(client))return PTR_ERR(client);
 spec.np=of_find_node_by_path("/clock-controller@fdd20000");if(!spec.np)return -ENODEV;
 clk=of_clk_get_from_provider(&spec);of_node_put(spec.np);
 if(IS_ERR(clk))return PTR_ERR(clk);
 if(clk_get_rate(clk)!=24000000){clk_put(clk);return -EINVAL;}
 v4l2_subdev_init(&sub,&ops);sub.owner=THIS_MODULE;sub.dev=dev;sub.fwnode=dev_fwnode(dev);
 strscpy(sub.name,"e11-gc2083",sizeof(sub.name));sub.flags=V4L2_SUBDEV_FL_HAS_DEVNODE;
 sub.entity.function=MEDIA_ENT_F_CAM_SENSOR;
 pm_runtime_enable(dev);
 r=gc_up();if(r)goto out;
 dev_info(dev,"GC2083 ID 2083 verified\n");gc_down();
 v4l2_ctrl_handler_init(&ctrls,2);
 v4l2_ctrl_new_int_menu(&ctrls,NULL,V4L2_CID_LINK_FREQ,0,0,freq);
 v4l2_ctrl_new_std(&ctrls,NULL,V4L2_CID_PIXEL_RATE,120000000,120000000,1,120000000);
 sub.ctrl_handler=&ctrls;
 r=ctrls.error;if(r)goto free;
 pad.flags=MEDIA_PAD_FL_SOURCE;
 r=media_entity_pads_init(&sub.entity,1,&pad);if(r)goto free;
 r=v4l2_async_register_subdev(&sub);if(!r)return 0;
 media_entity_cleanup(&sub.entity);
free:v4l2_ctrl_handler_free(&ctrls);
out:pm_runtime_disable(dev);clk_put(clk);return r;
}
static void end(struct platform_device *p){
 v4l2_async_unregister_subdev(&sub);media_entity_cleanup(&sub.entity);
 v4l2_ctrl_handler_free(&ctrls);pm_runtime_disable(&p->dev);clk_put(clk);
}
static const struct of_device_id ids[]={{.compatible="e11,camera-test"},{}};
static struct platform_driver drv={.driver={.name="e11-gc2083",.of_match_table=ids},.probe=begin,.remove=end};
module_platform_driver(drv);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("E11 GC2083 2-lane raw 1080p");


