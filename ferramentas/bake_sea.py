# Mar de vento: espectro direcional + iFFT, laco perfeito no tempo -> 32 quadros 256² RGBA8 (nx,nz,altura,espuma)
import numpy as np
rng=np.random.default_rng(7);N=256;L=24.;F=32;T=6.4;g=9.81
k=2*np.pi*np.fft.fftfreq(N,L/N);KX,KZ=np.meshgrid(k,k);K=np.hypot(KX,KZ);K[0,0]=1
kp=2*np.pi/9.; S=np.exp(-1.25*(kp/K)**2)/K**3.6
cosd=(KX*.35+KZ*.94)/K; S*=(.25+.75*np.clip(cosd,0,1)**2)*np.exp(-(K*.035)**2)*(K>2*np.pi/L*.9); S[0,0]=0
h0=np.sqrt(S)*(rng.normal(size=(N,N))+1j*rng.normal(size=(N,N)))
w=np.sqrt(g*K); w0=2*np.pi/T; w=np.maximum(np.round(w/w0),1)*w0
out=np.zeros((F,N,N,4),np.uint8);fr=[]
for f in range(F):
    H=h0*np.exp(-1j*w*f*T/F)
    ift=lambda A:np.real(np.fft.ifft2(A))
    h=ift(H);fr.append((h,ift(1j*KX*H),ift(1j*KZ*H),ift(-KX*KX/K*H*-1),ift(KZ*KZ/K*H)))
s=np.std([a[0] for a in fr]); sl=np.std([a[1:3] for a in fr])
print('slope/height',sl/s)
for f,(h,sx,sz,jx,jz) in enumerate(fr):
    j=(jx+jz); j=j/ j.std()
    out[f]=np.clip(np.dstack([sx/sl/8+.5,sz/sl/8+.5,h/s/8+.5,np.clip((j-1.2)/3,0,1)])*255+.5,0,255)
out.tofile('/home/claude/surf/data/sea_256x32.bin')
# espuma tileavel 1024²: R=renda (teia de bolhas) G=massa B=bolhas finas A=ruido largo
M=1024
def fbm(beta,lo,hi,seed):
    r=np.random.default_rng(seed);q=np.fft.fftfreq(M,1/M);a,b=np.meshgrid(q,q);R=np.hypot(a,b);R[0,0]=1
    A=R**(-beta)*(R>=lo)*(R<=hi);v=np.real(np.fft.ifft2(A*np.exp(2j*np.pi*r.random((M,M)))));v-=v.mean();return v/v.std()
from scipy.spatial import cKDTree
def worley(n,seed,wx,wy):
    r=np.random.default_rng(seed);p=r.random((n,2))
    P=np.vstack([p+[i,j] for i in(-1,0,1) for j in(-1,0,1)]);y,x=np.mgrid[0:M,0:M]/M
    d,_=cKDTree(P).query(np.c_[(x+wx).ravel(),(y+wy).ravel()],k=2,workers=-1)
    return ((d[:,1]-d[:,0])*np.sqrt(n)).reshape(M,M)
wx,wy=fbm(1.9,2,60,1)*.013,fbm(1.9,2,60,2)*.013
lace=np.zeros((M,M))
for n,a,wd in((90,1.,.20),(420,.75,.24),(2200,.5,.3)):
    e=worley(n,n,wx,wy);lace=np.maximum(lace,a*np.exp(-(e/wd)**1.3))
big=fbm(1.6,2,24,5);mass=fbm(1.35,4,300,6)
lace=lace*(.65+.35*np.clip(big*.5+.6,0,1.4))+.10*mass*lace
bub=worley(26000,9,wx*.3,wy*.3);bub=1-np.clip(bub/.55,0,1)
n1=lambda v:np.clip((v-np.percentile(v,.5))/(np.percentile(v,99.5)-np.percentile(v,.5)),0,1)
F4=np.dstack([n1(lace),n1(mass),n1(bub+.4*mass),n1(big)])
(F4*255).astype(np.uint8).tofile('/home/claude/surf/data/foam_1024.bin')
from PIL import Image
Image.fromarray((np.hstack([F4[:512,:512,0],F4[:512,:512,1],F4[:512,:512,2]])*255).astype(np.uint8)).save('/tmp/foam.png')
