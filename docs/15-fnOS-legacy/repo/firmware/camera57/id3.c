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
 if(ioctl(fd,GPIOHANDLE_SET_LINE_VALUES_IOCTL,&d)<0){perror("set");exit(1);}
}
static int get(int fd){
 struct gpiohandle_data d;
 if(ioctl(fd,GPIOHANDLE_GET_LINE_VALUES_IOCTL,&d)<0){perror("read");exit(1);}
 return d.values[0];
}
int s,c;
void start(void){set(s,1);set(c,1);set(s,0);set(c,0);}
int bit(int v){set(s,v);set(c,1);int b=get(s);set(c,0);return b;}
int sendbyte(int v){for(int i=7;i>=0;i--)bit(v&(1<<i));return bit(1);}
void readid(int addr,int reg){
 start();int n=sendbyte(addr*2)||sendbyte(reg>>8)||sendbyte(reg);
 if(!n){start();n=sendbyte(addr*2+1);}
 if(!n){int v=0;for(int i=0;i<8;i++)v=v*2+bit(1);bit(1);printf("%02x:%04x=%02x\n",addr,reg,v);}
 else printf("%02x NACK\n",addr);
 set(s,0);set(c,1);set(s,1);
}
int main(){
 c=line(4,13,1);s=line(4,12,1);
 int p=line(3,24,0),a=line(3,25,0);for(int j=1;j>=0;j--){set(a,j);usleep(150000);printf("avdd=%d pwdn=%d\n",get(a),get(p));set(c,0);set(s,0);printf("low=%d,%d\n",get(c),get(s));set(s,1);set(c,1);
 for(int i=0;i<=2;i++){set(p,i%2);usleep(180000);
 printf("pin=%d scl=%d sda=%d\n",get(p),get(c),get(s));
 if(get(c)&&get(s)){for(int z=8;z<120;z++){start();int ack=!sendbyte(z*2+1);if(ack){for(int k=0;k<9;k++)bit(1);printf("ACK %x\n",z);}set(s,0);set(c,1);set(s,1);}readid(0x30,0x3107);readid(0x30,0x3108);readid(0x37,0x03f0);readid(0x37,0x03f1);}}
 }set(p,0);set(a,0);return 0;
}


