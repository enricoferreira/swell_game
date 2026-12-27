# campo de distancia da secao da onda (luz e reflexo dentro do tubo), causticas e texturas de espuma/respingo
import numpy as np,struct
from PIL import Image
D='/home/claude/surf/data/'
b=open(D+'wave_profile.bin','rb').read();nv,np_=struct.unpack('<ii',b[:8]);S=np.frombuffer(b[8:],'<f4').reshape(np_,nv,4)[...,:2].astype(float)
W,Hh,NP=256,64,49;zz=-3+6*(np.arange(W)+.5)/W;yy=-.25+1.5*(np.arange(Hh)+.5)/Hh;Z,Y=np.meshgrid(zz,yy);out=np.zeros((NP,Hh,W),'<f2')
for k in range(NP):
    p=1+4*k/(NP-1);q=p/6*(np_-1);i=min(int(q),np_-2);L=S[i]*(1-q+i)+S[i+1]*(q-i);A=L[:-1];B=L[1:];d=B-A;dd=(d**2).sum(1)+1e-12
    best=np.full(Z.shape,9.);ins=np.zeros(Z.shape,int)
    for a,e,l,bb in zip(A,d,dd,B):
        t=np.clip(((Z-a[0])*e[0]+(Y-a[1])*e[1])/l,0,1);best=np.minimum(best,np.hypot(Z-a[0]-t*e[0],Y-a[1]-t*e[1]))
        c=(a[0]<=Z)!=(bb[0]<=Z)
        if abs(e[0])>1e-9:yy_=a[1]+(Z-a[0])*e[1]/e[0];ins+=c&(yy_>Y)
    out[k]=np.where(ins%2==1,-best,best)
out.tofile(D+'tubo_sdf.bin');print('sdf',out.min(),out.max())
rng=np.random.default_rng(4);n=256;C=[];M=[]
while len(M)<46:
    kx,ky=rng.integers(-9,10,2);r=np.hypot(kx,ky)
    if 2<r<9.2:M.append((kx,ky,int(round(np.sqrt(r)*1.0))*rng.choice([-1,1]) ,rng.random()*6.283,r**-1.7))
g=np.arange(n*4)/(n*4);X,Yy=np.meshgrid(g,g)
for k in range(32):
    gx=np.zeros_like(X);gy=np.zeros_like(X)
    for kx,ky,w,ph,am in M:
        c=-np.sin(6.283185*(kx*X+ky*Yy+w*k/32)+ph)*am;gx+=c*kx;gy+=c*ky
    st=np.hypot(gx.std(),gy.std());px=(X+gx/st*.050)*n%n;py=(Yy+gy/st*.050)*n%n;i=px.astype(int);l=py.astype(int);fx=px-i;fy=py-l;acc=np.zeros(n*n)
    for a,b_,w in((0,0,(1-fx)*(1-fy)),(1,0,fx*(1-fy)),(0,1,(1-fx)*fy),(1,1,fx*fy)):acc+=np.bincount((((l+b_)%n)*n+(i+a)%n).ravel(),w.ravel(),n*n)
    C.append(np.clip(acc.reshape(n,n)/16/5,0,1))
C=np.array(C);(C*255).astype(np.uint8).tofile(D+'caustica.bin');print('caustica',C.mean(),C.std())
import os;O='/home/claude/surf/assets/agua/';os.makedirs(O,exist_ok=True)
Image.fromarray(np.fromfile('/tmp/foam2.raw',np.uint8).reshape(2048,2048,4)).save(O+'espuma.img','WEBP',quality=90,exact=True,method=5)
for v in range(8):Image.fromarray(np.fromfile(f'/tmp/sp{v}.raw',np.uint8).reshape(1536,1536,3)).save(O+f'respingo{v}.img','WEBP',quality=88,method=5)
im=lambda a:Image.fromarray(np.clip(a,0,255).astype(np.uint8))
o=Image.new('L',(1100,560));
for j,k in enumerate((12,20,28)):o.paste(im(128+out[k][::-1]*300).resize((512,128)),(0,j*140))
o.paste(im(C[3]*255).resize((512,512)),(540,0));o.save('/tmp/g.jpg')
