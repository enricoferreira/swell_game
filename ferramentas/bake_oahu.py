# relevo generico de costa vulcanica (cristas erodidas), 1024x384 celulas; x ao longo da costa, z p/ dentro
import numpy as np
from scipy.ndimage import gaussian_filter,zoom
W,D=1024,384
r=np.random.default_rng(3)
def n(f,seed):
    r=np.random.default_rng(seed);a=r.random((int(D/W*f)+4,f+4));z=zoom(a,(D/(a.shape[0]-3),W/(a.shape[1]-3)),order=3)[:D,:W];return z
x=np.linspace(-1,1,W);z=np.linspace(0,1,D)[:,None]
base=np.clip((z-.10)/.55,0,1)**1.25
h=np.zeros((D,W));a=1;f=7
for o in range(7):
    m=1-np.abs(2*n(f,20+o)-1); h+=a*m**2; a*=.48; f*=2
h=(h-h.min())/(h.max()-h.min())
H=base*(.30+.95*h**1.15)*(.55+.6*gaussian_filter(n(5,77),12))
# erosao por gotas simplificada: escoa e cava
E=H.copy()
from numpy import roll
for it in range(90):
    nb=np.stack([roll(E,1,0),roll(E,-1,0),roll(E,1,1),roll(E,-1,1)]);low=nb.min(0);d=np.clip(E-low,0,.03)
    E-=d*.16*(E>.02)
E=.55*E+.45*H
E=E*900*np.clip((z-.04)/.3,0,1)
E.astype('<f4').tofile('/home/claude/surf/data/relief_1024x384.bin');print(E.max(),E[60].max())
