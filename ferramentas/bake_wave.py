# Perfil da onda: seções (z,y) em unidades de H, por fase de quebra p=0..6 -> textura RGBAF (z,y,espessura,arco)
import numpy as np, sys
from scipy.interpolate import PchipInterpolator
def sech(z): return 1/np.cosh(z)
z0=np.array([-7,-5,-3.6,-2.6,-1.9,-1.3,-.8,-.4,-.15,0,.1,.2,.3,.4,.5,.6,.7,.8,.92,1.05,1.2,1.4,1.65,1.95,2.3,2.7,3.1,3.5,4])
P0=np.c_[z0,.72*sech(z0/1.5)**2-.72*sech(4/1.5)**2*np.clip(z0/4,0,1)]
P1=np.array([(-7,0),(-5,.06),(-3.6,.17),(-2.5,.34),(-1.7,.53),(-1.05,.72),(-.6,.85),(-.25,.94),(-.05,.965),(.03,.972),(.07,.968),(.1,.96),(.125,.945),(.14,.93),(.15,.915),(.16,.9),(.17,.87),(.18,.84),(.195,.79),(.21,.73),(.23,.64),(.27,.52),(.34,.39),(.47,.26),(.7,.13),(1.05,.04),(1.6,-.01),(2.6,-.01),(4,0)])
P2=np.array([(-7,0),(-5,.07),(-3.6,.19),(-2.5,.38),(-1.7,.58),(-1.0,.77),(-.5,.9),(-.15,.97),(.1,1.0),(.3,1.0),(.46,.97),(.58,.92),(.67,.86),(.73,.8),(.76,.75),(.70,.79),(.62,.83),(.52,.86),(.4,.87),(.26,.84),(.1,.76),(-.02,.62),(-.06,.45),(.0,.28),(.18,.12),(.5,.02),(1.1,-.04),(2,-.03),(4,0)])
P3=np.array([(-7,0),(-5,.07),(-3.6,.2),(-2.5,.4),(-1.7,.6),(-1.0,.79),(-.5,.91),(-.1,.98),(.25,1.0),(.55,.97),(.82,.86),(1.03,.68),(1.13,.52),(1.195,.38),(1.22,.27),(1.17,.37),(1.08,.50),(.94,.65),(.72,.78),(.45,.86),(.15,.84),(-.12,.70),(-.27,.48),(-.25,.26),(-.05,.08),(.35,-.02),(1.0,-.05),(2.0,-.03),(4,0)])
def tail(a,b,n): return [(a[0]+(b[0]-a[0])*i/(n-1),a[1]+(b[1]-a[1])*i/(n-1)) for i in range(n)]
P4=np.array([(-7,0),(-5,.07),(-3.6,.18),(-2.5,.35),(-1.7,.5),(-1.0,.63),(-.5,.71),(-.1,.75),(.3,.78),(.65,.78),(1.0,.72),(1.28,.6),(1.48,.45),(1.6,.28),(1.68,.1)]+tail((1.71,.05),(1.98,-.02),10)+[(2.15,-.02),(2.5,-.02),(3,-.01),(4,0)])
P5=np.array([(-7,.0),(-5,.08),(-3.6,.16),(-2.5,.25),(-1.7,.32),(-1.0,.38),(-.5,.42),(-.1,.45),(.3,.47),(.65,.47),(1.0,.45),(1.3,.4),(1.55,.3),(1.72,.18),(1.85,.06)]+tail((1.88,.03),(2.1,-.01),10)+[(2.25,-.01),(2.6,-.01),(3.1,0),(4,0)])
P6=P5.copy(); P6[:,1]*=.55
NV,SUB=192,16
keys=[P0,P1,P2,P3,P4,P5,P6]
# spline por comprimento de corda
def dense(P,t):
    # catmull-rom centripeta no parametro de no
    n=len(P); out=np.zeros((len(t),2))
    Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]])
    for k,tt in enumerate(t):
        i=min(int(tt),n-2); f=tt-i
        p0,p1,p2,p3=Q[i],Q[i+1],Q[i+2],Q[i+3]
        d=lambda a,b:max(np.hypot(*(a-b))**.5,1e-4)
        d1,d2,d3=d(p0,p1),d(p1,p2),d(p2,p3)
        m1=(p1-p0)/d1-(p2-p0)/(d1+d2)+(p2-p1)/d2
        m2=(p2-p1)/d2-(p3-p1)/(d2+d3)+(p3-p2)/d3
        m1*=d2;m2*=d2
        out[k]=(2*f**3-3*f**2+1)*p1+(f**3-2*f**2+f)*m1+(-2*f**3+3*f**2)*p2+(f**3-f**2)*m2
    return out
# distribuicao de v: densidade pela media de arco de P2,P3, com piso
t=np.linspace(0,28,2801)
w=sum(np.r_[0,np.hypot(*np.diff(dense(P,t),axis=0).T)]*k for P,k in((P2,1),(P3,1),(P1,.4)))
w[t<5]*=.35; w[t>26]*=.35
w=w+w.sum()/len(t)*.35
c=np.cumsum(w);c=(c-c[0])/(c[-1]-c[0])
tv=np.interp(np.linspace(0,1,NV),c,t)
D=np.array([dense(P,tv) for P in keys])
ph=np.linspace(0,6,6*SUB+1)
S=PchipInterpolator(np.arange(7),D,axis=0)(ph)       # (fase, v, 2)
arc=np.zeros(S.shape[:2])                              # arco medido da frente p/ tras
seg=np.hypot(*np.moveaxis(np.diff(S,axis=1),2,0))
arc[:,:-1]=np.cumsum(seg[:,::-1],axis=1)[:,::-1]
# espessura: do ponto, raio p/ tras e um pouco p/ cima ate sair da agua
th=np.full(S.shape[:2],6.)
dr=np.array([-np.cos(.45),np.sin(.45)])
for a in range(len(ph)):
    A=S[a,:-1];B=S[a,1:]-A
    for i in range(NV):
        T=np.gradient(S[a],axis=0)[i];n=np.array([-T[1],T[0]]);n/=np.hypot(*n)+1e-9   # normal p/ fora
        o=S[a,i]-n*.012
        best=6.
        for d in(dr,-n):
            den=d[0]*B[:,1]-d[1]*B[:,0]
            ao=A-o
            with np.errstate(all='ignore'):
                s=(ao[:,0]*B[:,1]-ao[:,1]*B[:,0])/den; u=(ao[:,0]*d[1]-ao[:,1]*d[0])/den
            ok=(s>1e-3)&(u>=0)&(u<=1)
            if ok.any(): best=min(best,s[ok].min())
        th[a,i]=best
from scipy.ndimage import gaussian_filter
th=gaussian_filter(th,(1.0,2.0))
tex=np.dstack([S[...,0],S[...,1],th,arc]).astype('<f4')
open('/home/claude/surf/data/wave_profile.bin','wb').write(np.array([NV,len(ph)],'<i4').tobytes()+tex.tobytes())
print(tex.shape, 'crista v=',S[3*SUB,:,1].argmax()/(NV-1),'ponta v=',np.interp(14,tv,np.linspace(0,1,NV)),'arco',arc[:,0].min(),arc[:,0].max())
import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
f,ax=plt.subplots(2,1,figsize=(12,8))
for k,p in enumerate(ph[::4]):
    ax[0 if p<=3 else 1].plot(*S[k*4].T,lw=1,color=plt.cm.viridis(p/6),marker='.',ms=2)
for a in ax:a.set_aspect('equal');a.set_xlim(-3,3)
plt.savefig('/tmp/prof.png',dpi=80)
