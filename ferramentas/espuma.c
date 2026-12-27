// espuma: buracos que crescem em varias escalas + arraste turbulento + bolhas; 2048 com repeticao perfeita
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#define N 2048
static unsigned rs=12345;static float rf(){rs^=rs<<13;rs^=rs>>17;rs^=rs<<5;return (rs&0xffffff)/16777216.f;}
static float *wx,*wy;static float H1(int x,int y,int s){unsigned h=x*374761393u+y*668265263u+s*1274126177u;h=(h^(h>>13))*1274126177u;return ((h^(h>>16))&0xffffff)/16777216.f;}
static int md(int a,int m){a%=m;return a<0?a+m:a;}
static float ns(float x,float y,int per,int s){int i=floorf(x),j=floorf(y);float a=x-i,b=y-j;a=a*a*a*(a*(a*6-15)+10);b=b*b*b*(b*(b*6-15)+10);float q=H1(md(i,per),md(j,per),s),w=H1(md(i+1,per),md(j,per),s),e=H1(md(i,per),md(j+1,per),s),r=H1(md(i+1,per),md(j+1,per),s);return (q*(1-a)+w*a)*(1-b)+(e*(1-a)+r*a)*b;}
static float fb(float u,float v,int per,int s,int o){float r=0,a=.5f,t=0;for(int k=0;k<o;k++){r+=a*ns(u*per,v*per,per,s+k);t+=a;a*=.55f;per*=2;}return r/t;}
// distancia a parede entre celulas (F2-F1), pesos aleatorios
static float cell(float u,float v,int per,int s,float*id){float x=u*per,y=v*per;int i=floorf(x),j=floorf(y);float f1=9,f2=9;float w1=0;for(int b=-2;b<=2;b++)for(int a=-2;a<=2;a++){int ci=md(i+a,per),cj=md(j+b,per);float px=i+a+H1(ci,cj,s),py=j+b+H1(ci,cj,s+1);float w=H1(ci,cj,s+2)*.55f;float d=sqrtf((px-x)*(px-x)+(py-y)*(py-y))-w;if(d<f1){f2=f1;f1=d;w1=H1(ci,cj,s+3);}else if(d<f2)f2=d;}*id=w1;return f2-f1;}
int main(){unsigned char*o=malloc(N*N*4);
 #pragma omp parallel for
 for(int y=0;y<N;y++)for(int x=0;x<N;x++){float u=(x+.5f)/N,v=(y+.5f)/N;
  float a=u,b=v;for(int k=0;k<5;k++){int p=3<<k;float am=.050f/(1<<k)*(k==0?.8f:1.25f);float e=.5f/p*.2f;float gx=ns((a+e)*p,b*p,p,40+k)-ns((a-e)*p,b*p,p,40+k),gy=ns(a*p,(b+e)*p,p,40+k)-ns(a*p,(b-e)*p,p,40+k);a+=gy/(2*e*p)*am;b-=gx/(2*e*p)*am;}
  float id,i2,i3,i4;float c1=cell(a,b,7,1,&id),c2=cell(a+.31f,b+.17f,17,7,&i2),c3=cell(a+.7f,b+.2f,43,13,&i3),c4=cell(u,v,150,21,&i4),i5,c5=cell(u+.5f,v,330,31,&i5);
  float big=fb(a,b,3,60,5);
  // renda: paredes finas entre buracos; buraco pequeno dentro da parede grossa
  float w1=expf(-c1*c1*26.f)*.95f+.05f,w2=expf(-c2*c2*16.f),w3=expf(-c3*c3*9.f);
  float lace=fmaxf(w1*(.55f+.45f*w2)*(.70f+.30f*w3),w2*w2*(.30f+.62f*big)*(.6f+.4f*w3));lace*=.62f+.62f*fb(a,b,11,80,4);
  float mass=fb(a,b,6,90,6)*.62f+.38f*fb(u,v,24,120,5);mass=(mass-.28f)/.44f;
  float bub=fminf(c4*1.25f,1)*.55f+fminf(c5*1.3f,1)*.45f; bub*=.72f+.28f*i4;
  float gross=(fb(a,b,4,150,4)-.30f)/.40f;
  unsigned char*q=o+(y*N+x)*4;
  #define C(t) (unsigned char)(255*((t)<0?0:(t)>1?1:(t)))
  q[0]=C(lace);q[1]=C(mass);q[2]=C(bub);q[3]=C(gross);}
 FILE*F=fopen("/tmp/foam2.raw","wb");fwrite(o,1,N*N*4,F);fclose(F);return 0;}
