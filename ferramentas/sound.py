import numpy as np, sys
from scipy.signal import butter,sosfilt
from scipy.io import wavfile
sr=48000;T1=150/24;T=210/24;n=int(T*sr);r=np.random.default_rng(1);t=np.arange(n)/sr
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'bandpass',fs=sr,output='sos'),x)
def ns(): return r.normal(size=n)
def sm(a,b,x): k=np.clip((x-a)/(b-a),0,1);return k*k*(3-2*k)
def wob(f,s): 
    k=np.random.default_rng(s).random(int(T*f)+4);return np.interp(t*f,np.arange(len(k)),k)
inn=(1-sm(.80*T1,T1,t))*(t<T1)          # dentro do tubo
out=np.where(t<T1,sm(.75*T1,T1,t)*.8,1.0)
L=np.zeros(n);R=np.zeros(n)
roar=bp(ns(),35,160)*3.2; roar2=bp(ns(),35,160)*3.2
L+=roar*(.55+.5*wob(2.2,1)); R+=roar2*(.55+.5*wob(2.2,2))
cav=bp(ns(),190,430,3)*1.5; L+=cav*inn*(.5+.6*wob(3,3)); R+=cav*inn*(.6+.6*wob(3,4))      # ressonancia da cavidade
h1,h2=bp(ns(),1500,6500),bp(ns(),1500,6500)
L+=h1*.16*inn*(.5+wob(6,5)); R+=h2*.48*inn*(.6+.8*wob(7,6))        # cortina caindo a direita
L+=bp(ns(),500,2600)*.10*(.6+wob(5,8)); R+=bp(ns(),500,2600)*.10*(.6+wob(5,9))   # agua na prancha
c=.60*T1; sp=np.exp(-((t-c)/.42)**2)*(t<T1); w1,w2=bp(ns(),250,3800),bp(ns(),250,3800); L+=w1*1.25*sp; R+=w2*1.25*sp      # baforada
o1,o2=bp(ns(),300,5000),bp(ns(),300,5000); L+=o1*.34*out*(.5+.7*wob(3,10)); R+=o2*.34*out*(.5+.7*wob(3,11))
S=np.stack([L,R],1); S/=np.abs(S).max(); S=np.tanh(S*1.6)*.80
S*=(np.minimum(1,t/.35)*np.minimum(1,(T-t)/.5))[:,None]
wavfile.write('/tmp/som.wav',sr,(S*32767).astype(np.int16)); print(S.std())
