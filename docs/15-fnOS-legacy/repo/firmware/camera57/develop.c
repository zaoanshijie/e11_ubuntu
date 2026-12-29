#include <stdint.h>
#include <stdio.h>
#include <math.h>
#include <stdlib.h>
static uint16_t raw[1080][1920];
static int pix[540][960][3], hist[4096];
int main(void){
 if(fread(raw,1,sizeof raw,stdin)!=sizeof raw)return 1;
 double sum[3]={};
 for(int y=0;y<540;y++)for(int x=0;x<960;x++){
 int *p=pix[y][x];int i=y*2,j=x*2;
 p[0]=raw[i][j]-64;p[1]=(raw[i][j+1]+raw[i+1][j])/2-64;p[2]=raw[i+1][j+1]-64;
 for(int k=0;k<3;k++)sum[k]+=p[k]>0?p[k]:0;
 }
 double gain[]={fmin(3,(sum[1]+1)/(sum[0]+1)),1,fmin(3,(sum[1]+1)/(sum[2]+1))};
 for(int y=0;y<540;y++)for(int x=0;x<960;x++)for(int k=0;k<3;k++){
 int v=pix[y][x][k]*gain[k];hist[v<0?0:v>4095?4095:v]++;
 }
 int white=4095,count=0;while(white>12 && (count+=hist[white])<11000)white--;
 fprintf(stderr,"white=%d R=%g B=%g\n",white,gain[0],gain[2]);
 printf("P6\n960 540\n255\n");
 for(int y=0;y<540;y++)for(int x=0;x<960;x++)for(int k=0;k<3;k++){
 double v=pix[y][x][k]*gain[k]/white;
 putchar(v<=0?0:v>=1?255:255*sqrt(v));
 }
}
