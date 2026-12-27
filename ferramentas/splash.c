// respingos simulados: milhares de gotas com arrasto, gravidade e ar turbulento; 8 variacoes x 36 quadros de 256
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#define N 256
#define FR 36
static unsigned rs=1; static float rf(){rs^=rs<<13;rs^=rs>>17;rs^=rs<<5;return (rs&0xffffff)/16777216.f;} static float rn(){return sqrtf(-2*logf(rf()+1e-7f))*cosf(6.2831853f*rf());}
static float h3(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u*3u+z*1274126177u;h=(h^(h>>13))*1274126177u;return ((h^(h>>16))&0xffffff)/8388608.f-1.f;}
static float ns(float x,float y,float z){int i=floorf(x),j=floorf(y),k=floorf(z);float a=x-i,b=y-j,c=z-k;a=a*a*(3-2*a);b=b*b*(3-2*b);c=c*c*(3-2*c);float r=0;for(int d=0;d<8;d++){float w=((d&1)?a:1-a)*((d&2)?b:1-b)*((d&4)?c:1-c);r+=w*h3(i+(d&1),j+((d>>1)&1),k+(d>>2));}return r;}
static float fb(float x,float y,float z){return ns(x,y,z)+.5f*ns(x*2.1f+7,y*2.1f,z*2.1f)+.25f*ns(x*4.3f,y*4.3f+3,z*4.3f);}
static void curl(float x,float y,float z,float s,float*o){float e=.08f;
 #define A(px,py,pz,q) ns((px)*s+q*31.7f,(py)*s+q*17.3f,(pz)*s+q*5.1f)
 o[0]=((A(x,y+e,z,3)-A(x,y-e,z,3))-(A(x,y,z+e,2)-A(x,y,z-e,2)))/(2*e);o[1]=((A(x,y,z+e,1)-A(x,y,z-e,1))-(A(x+e,y,z,3)-A(x-e,y,z,3)))/(2*e);o[2]=((A(x+e,y,z,2)-A(x-e,y,z,2))-(A(x,y+e,z,1)-A(x,y-e,z,1)))/(2*e);}
typedef struct{float x,y,z,u,v,w,r,t0,m;}Pt;
#define G3 56
static float g3[G3][G3][G3],T3[G3][G3][G3];
int main(int c,char**a){int var=atoi(a[1]);rs=777+var*9176;for(int i=0;i<20;i++)rf();int kind=var<4?0:(var<6?1:2);int M=kind==2?90000:130000;Pt*P=malloc(sizeof(Pt)*M);float sd=var*13.7f;
 for(int i=0;i<M;i++){Pt*p=P+i;float q=rf();p->r=kind==2?.0012f*(1+rf()):(.0011f*powf(1-.985f*q,-.42f));if(p->r>.016f)p->r=.016f;
  if(kind==0){float an=6.2831853f*rf();float th=rf();float lig=fb(an*1.6f+sd,sd,th*2.f);float lg2=ns(an*7+sd,sd*2,0);p->t0=.30f*powf(rf(),1.6f)*(1+.5f*lig);if(p->t0<0)p->t0=0;float sp=(.74f+.80f*lig+.55f*lg2)*(.45f+.80f*rf());if(sp<.1f)sp=.1f;float el=.35f+.75f*th;p->x=.05f*cosf(an)+.02f*rn();p->z=.05f*sinf(an)+.02f*rn();p->y=.0f;p->u=sp*cosf(an)*(1-el*.72f)*1.0f+(.18f*ns(sd,1,1));p->w=sp*sinf(an)*(1-el*.72f);p->v=sp*(1.05f*el+.35f);}
  else if(kind==1){float s=rf();float lig=fb(s*5+sd,sd,1);float lg2=ns(s*19+sd,sd*2,0);p->t0=.42f*rf()+.05f*lig;if(p->t0<0)p->t0=0;float an=.22f+1.05f*s+.12f*lg2;float sp=(1.30f+.85f*lig+.65f*lg2)*(.5f+.6f*rf());p->x=-.34f+.03f*rn();p->y=.01f*rf();p->z=.10f*(rf()-.5f);p->u=sp*cosf(an);p->v=sp*sinf(an);p->w=.10f*rn()+.14f*lg2;}
  else{float an=6.2831853f*rf(),R=.15f*powf(rf(),.7f);p->t0=.10f*rf();p->x=R*cosf(an)*(1+.5f*ns(an*2,sd,0));p->z=R*sinf(an);p->y=.38f+.09f*rn();p->u=.12f*rn();p->v=.12f+.12f*rn();p->w=.1f*rn();}
  p->m=1;}
 static float D[N][N],L[N][N];unsigned char*out=malloc(6*N*6*N*3);memset(out,0,6*N*6*N*3);float T=kind==2?1.6f:1.12f;int SUB=6;float dt=T/FR/SUB;float t=0;
 for(int f=0;f<FR;f++){for(int s=0;s<SUB;s++){t+=dt;
  for(int i=0;i<M;i++){Pt*p=P+i;if(t<p->t0||p->m<=0)continue;float air[3];curl(p->x,p->y-t*.1f,p->z+sd,3.2f,air);float a2[3];curl(p->x+5,p->y-t*.2f,p->z+sd,8.5f,a2);for(int q=0;q<3;q++)air[q]=air[q]*(kind==2?.6f:1.f)+a2[q]*(kind==2?.42f:.30f);float am=kind==2?.075f:.11f;air[0]*=am;air[1]=air[1]*am+(kind==2?.05f:0);air[2]*=am;
   float k=kind==2?5.f:.0011f/p->r*3.4f;float e=1-expf(-k*dt);p->u+=(air[0]-p->u)*e;p->v+=(air[1]-p->v)*e;p->w+=(air[2]-p->w)*e;p->v-=(kind==2?.12f:2.6f)*dt*(kind==2?1:fminf(p->r/.0030f+.25f,1.f));p->x+=p->u*dt;p->y+=p->v*dt;p->z+=p->w*dt;if(p->y<-.02f&&kind!=2)p->m=0;}}
  memset(g3,0,sizeof g3);
  #define GI(v,o) (int)(((v)+o)*G3/1.2f)
  for(int i=0;i<M;i++){Pt*p=P+i;if(t<p->t0||p->m<=0)continue;int x=GI(p->x,.6f),y=GI(p->y,.1f),z=GI(p->z,.6f);if(x<0||y<0||z<0||x>=G3||y>=G3||z>=G3)continue;g3[x][y][z]+=p->r*p->r;}
  float sc=9000.f*1e-0f;for(int x=0;x<G3;x++)for(int y=G3-1;y>=0;y--)for(int z=0;z<G3;z++){float px=x,py=y,pz=z,s=0;for(int k=0;k<34;k++){px+=-.42f;py+=.84f;pz+=.34f;int q=px,r=py,w=pz;if(q<0||r<0||w<0||q>=G3||r>=G3||w>=G3)break;s+=g3[q][r][w];}T3[x][y][z]=expf(-s*sc*.55f);}
  memset(D,0,sizeof D);memset(L,0,sizeof L);float life=t/T;
  for(int i=0;i<M;i++){Pt*p=P+i;if(t<p->t0||p->m<=0)continue;float X=(p->x+.6f)/1.2f*N,Y=N-1-(p->y+.10f)/1.2f*N;int x=GI(p->x,.6f),y=GI(p->y,.1f),z=GI(p->z,.6f);float tr=1;if(x>=0&&y>=0&&z>=0&&x<G3&&y<G3&&z<G3)tr=T3[x][y][z];
   float soft=kind==2?5.0f+6.f*life:(p->r<.0016f?2.2f+3.2f*life:.62f+p->r*60);float am=kind==2?.20f:(p->r<.0016f?.42f:2.2f*p->r/.004f);float age=(t-p->t0);am*=kind==2?1:(p->r<.0016f?expf(-age*1.3f):1);int R=ceilf(soft*2.2f);float w=am/(soft*soft);
   for(int j=-R;j<=R;j++)for(int q=-R;q<=R;q++){int xx=(int)X+q,yy=(int)Y+j;if(xx<0||yy<0||xx>=N||yy>=N)continue;float dx=xx+.5f-X,dy=yy+.5f-Y;float g=w*expf(-(dx*dx+dy*dy)/(soft*soft));D[yy][xx]+=g;L[yy][xx]+=g*tr;}}
  float fade=life>.72f?1-(life-.72f)/.28f:1;fade=fade*fade*(3-2*fade);int ox=(f%6)*N,oy=(f/6)*N;
  for(int y=0;y<N;y++)for(int x=0;x<N;x++){float e=fminf(fminf(x,N-1-x)/22.f,fminf((y+2)/8.f,(N-8-y)/26.f));e=e<0?0:e>1?1:e;float A=(1-expf(-D[y][x]*(kind==2?.42f:.46f)))*fade*e;float l=D[y][x]>1e-4f?L[y][x]/D[y][x]:.8f;unsigned char*o=out+((oy+y)*6*N+ox+x)*3;o[0]=255*A;o[1]=255*fminf(l,1);o[2]=0;}}
 char nm[64];sprintf(nm,"/tmp/sp%d.raw",var);FILE*F=fopen(nm,"wb");fwrite(out,1,6*N*6*N*3,F);fclose(F);return 0;}
