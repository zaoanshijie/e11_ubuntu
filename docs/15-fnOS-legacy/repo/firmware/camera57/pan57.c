// E11 TMI8150B. Small relative test only. No homing or end-stop search.
#include <linux/gpio.h>
#include <linux/spi/spidev.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <sys/file.h>
#include <fcntl.h>
static int spi,enable=-1;
static void off(void){
 if(enable>=0){
 struct gpiohandle_data d={{0}};
 ioctl(enable,GPIOHANDLE_SET_LINE_VALUES_IOCTL,&d);
 close(enable);enable=-1;
 }
}
static void check(int r){if(r<0){perror("E11 pan");exit(1);}}
static int rd(int a){
 uint16_t tx=a<<8,rx=0;
 struct spi_ioc_transfer t={.tx_buf=(uintptr_t)&tx,.rx_buf=(uintptr_t)&rx,.len=2};
 int r=ioctl(spi,SPI_IOC_MESSAGE(1),&t);check(r);
 if(r!=2)exit(2);
 return rx&255;
}
static void wr(int a,int v){
 uint16_t w=((a|128)<<8)|(v&255);
 if(write(spi,&w,2)!=2){perror("SPI write");exit(3);}
}
int main(int argc,char **argv){
 if(argc!=2||(strcmp(argv[1],"read")&&strcmp(argv[1],"left")&&strcmp(argv[1],"right")))return 2;
 spi=open("/dev/spidev3.0",O_RDWR);check(spi);check(flock(spi,LOCK_EX|LOCK_NB));
 uint8_t mode=0,bits=16;uint32_t speed=1000000;
 check(ioctl(spi,SPI_IOC_WR_MODE,&mode));
 check(ioctl(spi,SPI_IOC_WR_BITS_PER_WORD,&bits));
 check(ioctl(spi,SPI_IOC_WR_MAX_SPEED_HZ,&speed));
 int gpio=open("/dev/gpiochip3",O_RDONLY);check(gpio);
 struct gpiohandle_request req={.lines=1,.lineoffsets={26},.flags=GPIOHANDLE_REQUEST_OUTPUT,.default_values={1},.consumer_label="E11 pan"};
 check(ioctl(gpio,GPIO_GET_LINEHANDLE_IOCTL,&req));enable=req.fd;atexit(off);
 usleep(100000);
 printf("id=%02x %02x cfg=%02x\n",rd(0),rd(1),rd(31));
 if(!strcmp(argv[1],"read"))return 0;
 wr(2,3);wr(2,0x8b);wr(31,2);
 if(rd(31)!=2){fprintf(stderr,"No verified readback\n");return 4;}
 wr(31,3);wr(6,6);wr(0x16,6);
 int left=!strcmp(argv[1],"left");
 wr(5,left?0x75:0x7a);
 wr(2,0x8b);wr(4,7);
 int turns=left?4:8192-4;
 wr(11,turns);wr(12,turns>>8);wr(10,0);wr(15,0);
 wr(4,0x87);
 usleep(650000);
 wr(4,7);
 printf("count=%02x %02x\n",rd(9),rd(8));
 return 0;
}
