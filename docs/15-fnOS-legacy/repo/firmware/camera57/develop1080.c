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

 unsigned char lut[3][1024];
 for(int k=0;k<3;k++)for(int i=0;i<1024;i++){
  double v=(i-64)*gain[k]/white;
  lut[k][i]=v<=0?0:v>=1?255:255*sqrt(v);
 }
 printf("P6\n1920 1080\n255\n");
 for(int y=0;y<1080;y++){
  unsigned char out[1920*3];int u=y?y-1:1,d=y<1079?y+1:1078;
  for(int x=0;x<1920;x++){
   int l=x?x-1:1,r=x<1919?x+1:1918;
   int h=raw[y][l]+raw[y][r],v=raw[u][x]+raw[d][x],c=raw[y][x];
   int a=(raw[u][l]+raw[u][r]+raw[d][l]+raw[d][r]+2)/4;
   int rgb[3],k=(y&1)*2;
   if((x^y)&1){rgb[1]=c;rgb[k]=h/2;rgb[2-k]=v/2;}
   else{rgb[1]=(h+v+2)/4;rgb[k]=c;rgb[2-k]=a;}
   for(int j=0;j<3;j++)out[3*x+j]=lut[j][rgb[j]>1023?1023:rgb[j]];
  }
  fwrite(out,1,sizeof out,stdout);
 }
}
