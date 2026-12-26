# ceus fotografados (ambientCG, CC0): metade de cima, sol centralizado, luz extraida da propria foto -> RGBE9995 2048x512
import numpy as np,OpenEXR,json
from PIL import Image
def load(p):
    f=OpenEXR.File(p);c=f.channels();k='RGB' if 'RGB' in c else ('RGBA' if 'RGBA' in c else None)
    if k:return c[k].pixels[...,:3].astype(np.float32)
    return np.dstack([c[x].pixels for x in 'RGB']).astype(np.float32)
def rgbe(a):
    a=np.clip(a,0,65408);m=a.max(2);e=np.maximum(-16,np.floor(np.log2(np.maximum(m,1e-9))))+1+15
    d=2.0**(e-15-9);mm=np.floor(m/d+.5);e=np.where(mm==512,e+1,e);d=2.0**(e-15-9)
    q=np.clip(np.floor(a/d[...,None]+.5),0,511).astype(np.uint32);return q[...,0]|(q[...,1]<<9)|(q[...,2]<<18)|(e.astype(np.uint32)<<27)
S=[('manha','DaySkyHDRI040B',.46),('meiodia','DaySkyHDRI069B',.50),('tarde','EveningSkyHDRI046B',.26),('nublado','DaySkyHDRI031B',.36),('tempestade','DaySkyHDRI020B',.15)]
info={}
for n,f,t in S:
    a=load(f'/tmp/{f}.exr');h,w,_=a.shape;a=a[:h//2];L=a@[.21,.72,.07]
    from scipy.ndimage import gaussian_filter
    g=gaussian_filter(L,3,mode=('nearest','wrap'));y,x=np.unravel_index(g.argmax(),g.shape);alt=90-180*(y+.5)/h
    th=(np.arange(h//2)+.5)/h*np.pi;W=np.sin(th)[:,None]*np.ones((1,w))
    clip=np.percentile(L,99.2);m=np.minimum(L,clip);avg=(m*W).sum()/W.sum();a=a*(t/avg)
    a=np.roll(a,w//2-x,1);L=a@np.array([.21,.72,.07],np.float32)
    yy,xx=np.mgrid[0:h//2,0:w];near=(np.hypot((xx-w/2)*np.sin(th)[y],yy-y)<w*.02);sun=np.median(a[near&(L<np.percentile(L[near],70))],0)
    sky=(np.minimum(a,t*6)*W[...,None]*np.cos(th)[:,None,None]).sum((0,1))/(W*np.cos(th)[:,None]).sum()
    hz=np.minimum(a[int(h*.47):],t*6).mean((0,1));a=a*np.minimum(1,14/np.maximum(L,1e-6))[...,None]
    open(f'/home/claude/surf/assets/ceu/{n}.bin','wb').write(rgbe(a).astype('<u4').tobytes())
    info[n]={'alt':round(float(alt),1),'peak':float(g.max()/avg),'sky':[round(float(v),3) for v in sky],'horizonte':[round(float(v),3) for v in hz],'halo':[round(float(v/sun.max()),3) for v in sun]};print(n,a.shape,info[n])
    Image.fromarray((np.clip(a/(a+.6)*1.6,0,1)**(1/2.2)*255).astype(np.uint8)).save(f'/tmp/ceu_{n}.jpg')
json.dump(info,open('/home/claude/surf/assets/ceu/info.json','w'),indent=1)
o=Image.new('RGB',(2048,512*5))
for i,s in enumerate(S):o.paste(Image.open(f'/tmp/ceu_{s[0]}.jpg').resize((2048,512)),(0,512*i))
o.resize((1200,1500)).save('/tmp/th.jpg',quality=88)
