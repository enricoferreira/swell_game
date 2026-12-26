import numpy as np
from scipy.signal import butter,sosfilt
sr=32000;r=np.random.default_rng(3)
def bp(x,a,b,o=2):
    y=np.concatenate([x,x]);return sosfilt(butter(o,[a,min(b,15500)],'bandpass',fs=sr,output='sos'),y)[len(x):]
def loop(x,f=.5):
    k=int(f*sr);a=np.linspace(0,1,k);b=x[k:].copy();b[-k:]=b[-k:]*np.sqrt(1-a)+x[:k]*np.sqrt(a);return b
def wob(n,f,s,lo,hi):
    m=max(int(n/sr*f),2);k=np.random.default_rng(s).random(m);k=np.r_[k,k[0]];return lo+(hi-lo)*np.interp(np.linspace(0,m,n),np.arange(m+1),k)
def N(n): return r.normal(size=n)
def st(f,T,pk=.8):
    n=int((T+.5)*sr);x=np.stack([loop(f(n,c)) for c in(0,1)],1);x=np.tanh(x/np.abs(x).max()*1.5);x*=pk/np.abs(x).max();return x
D='/home/claude/surf/data/snd_'
def save(n,x): (x*32767).astype('<i2').tofile(D+n+'.raw')
save('mar',st(lambda n,c:bp(N(n),60,500)*1.6*wob(n,.5,1+c,.4,1)+bp(N(n),500,3000)*.8*wob(n,.6,3+c,.2,1),8))
save('tubo',st(lambda n,c:bp(N(n),35,160)*3*wob(n,2,5+c,.5,1)+bp(N(n),180,430,3)*1.6*wob(n,3,7+c,.5,1.1)+bp(N(n),1500,6000)*(.15 if c==0 else .42)*wob(n,6,9+c,.5,1.2),6))
save('quebra',st(lambda n,c:bp(N(n),40,220)*2.4*wob(n,2,11+c,.5,1)+bp(N(n),300,5500)*1.0*wob(n,4,13+c,.4,1),6))
save('prancha',st(lambda n,c:bp(N(n),700,7000)*wob(n,9,15+c,.5,1),4))
save('vento',st(lambda n,c:bp(N(n),120,900)*wob(n,.8,17+c,.2,1)+bp(N(n),900,2500)*.2*wob(n,1.2,19+c,0,1),8,.6))
save('fundo',st(lambda n,c:bp(N(n),30,240)*2*wob(n,1.5,21+c,.5,1),4))
def one(T,f):
    n=int(T*sr);t=np.arange(n)/sr;x=np.stack([f(n,t),f(n,t)],1);return x/np.abs(x).max()*.85
save('splash',one(1.3,lambda n,t:bp(N(n),200,7000)*np.exp(-t*4.2)*np.minimum(t/.015,1)+bp(N(n),50,300)*1.6*np.exp(-t*6)))
save('vaca',one(2.6,lambda n,t:bp(N(n),45,900)*2*np.exp(-t*1.3)*np.minimum(t/.05,1)+bp(N(n),900,5000)*np.exp(-t*3)))
save('remada',one(.55,lambda n,t:bp(N(n),350,3500)*np.exp(-((t-.16)/.10)**2)))
save('passo',one(.22,lambda n,t:bp(N(n),500,4200)*np.exp(-((t-.05)/.035)**2)+bp(N(n),90,300)*.8*np.exp(-t*40)))
save('agua_passo',one(.6,lambda n,t:bp(N(n),300,4000)*np.exp(-((t-.12)/.09)**2)))
save('baforada',one(1.6,lambda n,t:bp(N(n),200,4200)*np.exp(-((t-.6)/.33)**2)))
