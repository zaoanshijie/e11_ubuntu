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
 if(fd<0){perror("i2c-2");return 1;}
 int p=line(3,24,0),a=line(3,25,0);
 set(a,1);usleep(30000);
 for(int i=1;i>=0;--i){
 set(p,i);usleep(150000);printf("PWDN physical %d\n",get(p));
 id(fd,0x30,0x3107);id(fd,0x30,0x3108);
 id(fd,0x37,0x03f0);id(fd,0x37,0x03f1);}
 set(p,0);set(a,0);close(fd);return 0;
}

