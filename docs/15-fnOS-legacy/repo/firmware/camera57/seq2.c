#include <linux/gpio.h>
#include <fcntl.h>
#include <stdio.h>
#include <sys/ioctl.h>
#include <unistd.h>
#include <stdlib.h>
static int line(int chip,int n,int od){
 char p[64];sprintf(p,"/dev/gpiochip%d",chip);
 int fd=open(p,O_RDONLY);
 struct gpiohandle_request r={.lines=1,.lineoffsets={n},.flags=GPIOHANDLE_REQUEST_OUTPUT|(od?GPIOHANDLE_REQUEST_OPEN_DRAIN:0),.default_values={od},.consumer_label="E11-ID"};
 if(ioctl(fd,GPIO_GET_LINEHANDLE_IOCTL,&r)<0){perror(p);exit(1);}
 close(fd);return r.fd;
}
static void set(int fd,int v){
 struct gpiohandle_data d={{!!v}};
 if(ioctl(fd,GPIOHANDLE_SET_LINE_VALUES_IOCTL,&d)<0){perror("set");exit(1);}usleep(10);
}
static int get(int fd){
 struct gpiohandle_data d;
 if(ioctl(fd,GPIOHANDLE_GET_LINE_VALUES_IOCTL,&d)<0){perror("read");exit(1);}
 return d.values[0];
}
#include <linux/i2c.h>
#include <linux/i2c-dev.h>
#include <fcntl.h>
#include <sys/ioctl.h>
#include <stdio.h>
#include <unistd.h>
static void id(int fd,int a,int r){
 unsigned char addr[]={r>>8,r&255},v=0;
 struct i2c_msg m[]={{a,0,2,addr},{a,I2C_M_RD,1,&v}};
 struct i2c_rdwr_ioctl_data x={m,2};
 printf("0x%02x/0x%04x ",a,r);fflush(stdout);
 if(ioctl(fd,I2C_RDWR,&x)!=2)perror("read");else printf("0x%02x\n",v);
}
int main(void){
 int fd=open("/dev/i2c-2",O_RDWR);
 if(fd<0)return 1;
 int a=line(3,25,0),p=line(3,24,0),ir=line(0,12,0),en=line(3,22,0);
 set(en,0);set(ir,1);usleep(20000);set(p,0);usleep(5000);
 set(a,1);usleep(150);set(p,1);usleep(150);
 if(system("/sbin/insmod ./camclock.ko"))return 2;
 for(int n=0;n<5;n++){
 if(n==2)set(p,0);
 if(n==3)set(p,1);
 if(n==4)set(a,0);
 usleep(n?300000:4500);
 printf("avdd=%d pwdn=%d ir=%d en=%d\n",get(a),get(p),get(ir),get(en));
 id(fd,0x30,0x3107);id(fd,0x30,0x3108);id(fd,0x37,0x03f0);id(fd,0x37,0x03f1);
 if(n==0)system("grep -E '0058:|005c:|0064:|006c:' /sys/kernel/debug/regmap/*fdc60000/registers |head -4; grep -A5 gpiochip3 /sys/kernel/debug/gpio; cat /sys/kernel/debug/clk/clk_cam0_out/clk_enable_count");
 if(n>0)system("/usr/sbin/i2cdetect -r -y 2 | grep -Ev '^..: *(-- *)+$'");
 }
 set(p,0);set(a,0);set(ir,0);return system("/sbin/rmmod camclock")!=0;
}

