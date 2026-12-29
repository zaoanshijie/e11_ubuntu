#include <stdint.h>
#include <stdio.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>
static uint16_t raw[1080][1920];
#include "grab.h"
static unsigned char lut[3][1024],out[1920*3];
static inline unsigned char sat(int v){return v>255?255:v<0?0:v;}
static inline void pixel(int x,int r,int g,int b){
 int rr=lut[0][r&1023],gg=lut[1][g&1023],bb=lut[2][b&1023];
 int l=(rr+gg*2+bb)>>2;
 out[3*x]=sat(rr+((rr-l)*3>>3));
 out[3*x+1]=sat(gg+((gg-l)*3>>3));
 out[3*x+2]=sat(bb+((bb-l)*3>>3));
}
int main(int argc,char **argv){
 int live=argc>1,n=0;
 double scale=0,R=1.8,B=1.55;
 if(live)startcam(argv[1]);while(live?grab():fread(raw,1,sizeof raw,stdin)==sizeof raw){
 n++;
 double s[3]={};int hist[1024]={},cnt=0,clip=0;
 for(int y=0;y<1080;y+=8)for(int x=0;x<1920;x+=8){
 int r=raw[y][x],g=raw[y][x+1],b=raw[y+1][x+1];
 hist[g&1023]++;cnt++;if(g>1000)clip++;
 if(g<80||g>800||r<68||b<68||r>900||b>900)continue;
 s[0]+=r-64;s[1]+=g-64;s[2]+=b-64;
 }
 int mid=0,q=0;while(mid<1023&&(q+=hist[mid])<cnt/2)mid++;
 double k=(!live||n==1)?1:.09;
 R+=k*(fmin(2.65,fmax(1.25,(s[1]+1)/(s[0]+1)*1.06))-R);
 B+=k*(fmin(2.4,fmax(1.1,(s[1]+1)/(s[2]+1)*1.01))-B);
 scale+=k*(fmax(14,(mid-64)*4.2)-scale);
 if(!live)fprintf(stderr,"median=%d clipped=%.2f%% R=%.2f B=%.2f\n",mid,100.*clip/cnt,R,B);
 double gain[]={R,1,B};
 for(int j=0;j<3;j++)for(int i=0;i<1024;i++){
 double v=fmax(0,(i-65)*gain[j]/scale);
 lut[j][i]=sat((int)(263*sqrt(v/(1+v))));
 }
 if(live){
 for(int y=0;y<1080;y+=2){
 for(int x=0;x<1920;x+=2)pixel(x/2,raw[y][x],(raw[y][x+1]+raw[y+1][x])/2,raw[y+1][x+1]);
 fwrite(out,1,2880,stdout);}
 continue;
 }
 printf("P6\n1920 1080\n255\n");
 for(int y=0;y<1080;y++){
 int u=y?y-1:1,d=y<1079?y+1:1078;
 for(int x=0;x<1920;x++){
 int l=x?x-1:1,r=x<1919?x+1:1918;
 int h=raw[y][l]+raw[y][r],v=raw[u][x]+raw[d][x],c=raw[y][x];
 int a=(raw[u][l]+raw[u][r]+raw[d][l]+raw[d][r]+2)/4;
 int rgb[3],j=(y&1)*2;
 if((x^y)&1){rgb[1]=c;rgb[j]=h/2;rgb[2-j]=v/2;}
 else{rgb[1]=(h+v+2)/4;rgb[j]=c;rgb[2-j]=a;}
 pixel(x,rgb[0],rgb[1],rgb[2]);
 }
 fwrite(out,1,sizeof out,stdout);
 }
 return 0;
 }
 if(live){xio(VIDIOC_STREAMOFF,&type);close(fd);}return live?0:1;
}

