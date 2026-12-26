import numpy as np
from scipy.spatial import cKDTree
N=64
def fb(beta,lo,hi,seed):
    r=np.random.default_rng(seed);q=np.fft.fftfreq(N,1/N);a,b,c=np.meshgrid(q,q,q);R=np.sqrt(a*a+b*b+c*c);R[0,0,0]=1
    v=np.real(np.fft.ifftn(R**(-beta)*(R>=lo)*(R<=hi)*np.exp(2j*np.pi*r.random((N,)*3))));return (v-v.mean())/v.std()
def wor(n,seed):
    r=np.random.default_rng(seed);p=r.random((n**3,3))/n+np.stack(np.meshgrid(*[np.arange(n)]*3),-1).reshape(-1,3)/n
    P=np.vstack([p+[i,j,k] for i in(-1,0,1) for j in(-1,0,1) for k in(-1,0,1)]);g=np.stack(np.meshgrid(*[np.arange(N)/N]*3,indexing='ij'),-1).reshape(-1,3)
    d,_=cKDTree(P).query(g,workers=-1);return 1-np.clip(d.reshape(N,N,N)*n,0,1)
w=.6*wor(4,1)+.27*wor(8,2)+.13*wor(16,3)
p=fb(1.9,1,20,4)*.12+.5
v=np.clip(w*.65+p*.5-.12,0,1);v=(v-v.min())/(v.max()-v.min())
(v*255).astype(np.uint8).tofile('/home/claude/surf/data/cloud_64.bin')
