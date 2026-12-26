import json,numpy as np
D='/home/claude/dl/mh/makehuman/data/'
V=[];F=[];FT=[];VT=[];G=[];g=''
for l in open(D+'3dobjs/base.obj'):
    if l.startswith('v '):V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '):VT.append([float(x) for x in l.split()[1:3]])
    elif l.startswith('g '):g=l.split()[1]
    elif l.startswith('f '):F.append([int(x.split('/')[0])-1 for x in l.split()[1:]]);G.append(g);FT.append([int(x.split('/')[1])-1 for x in l.split()[1:]])
V=np.array(V);VT=np.array(VT);G=np.array(G)
def tgt(f,w):
    for l in open(D+'targets/macrodetails/'+f):
        if l[0]!='#' and l.strip():
            a=l.split();V[int(a[0])]+=w*np.array([float(x) for x in a[1:4]])
for f,w in(('caucasian-male-young.target',1),('universal-male-young-averagemuscle-averageweight.target',.45),('universal-male-young-maxmuscle-averageweight.target',.55),
           ('proportions/male-young-maxmuscle-averageweight-idealproportions.target',.5)):tgt(f,w)
sk=json.load(open(D+'rigs/default.mhskel'));W=json.load(open(D+'rigs/default_weights.mhw'))['weights']
J=lambda n:V[sk['joints'][n]].mean(0)
B=['pelvis','spine','chest','neck','head']+[b+s for s in('L','R') for b in('uarm','farm','hand','fa','fb','thigh','shin','foot')]
def red(b):
    s=b[-1] if b[-2]=='.' else ''; n=b.split('.')[0]
    if n=='root' or n=='pelvis':return 'pelvis'
    if n in('spine05','spine04','spine03'):return 'spine'
    if n in('spine02','spine01','breast','clavicle','shoulder01'):return 'chest'
    if n.startswith('neck'):return 'neck'
    if n.startswith('upperarm'):return 'uarm'+s
    if n.startswith('lowerarm'):return 'farm'+s
    if n=='wrist' or n.startswith('metacarpal') or n.startswith('finger1'):return 'hand'+s
    if n.startswith('finger'):return ('fa' if n.endswith('-1') else 'fb')+s
    if n.startswith('upperleg'):return 'thigh'+s
    if n.startswith('lowerleg'):return 'shin'+s
    if n.startswith('foot') or n.startswith('toe'):return 'foot'+s
    return 'head'
M=np.zeros((len(V),len(B)))
for b,l in W.items():
    k=B.index(red(b))
    for i,w in l:M[i,k]+=w
print('sem peso',(M.sum(1)==0).sum())
body=np.unique([i for f,g in zip(F,G) if g=='body' for i in f])
y0=V[body,1].min();h=V[body,1].max()-y0;S=1.78/h
T=lambda p:(p-np.array([0,y0,0]))*S
jp={'pelvis':J('root____head'),'spine':J('spine04____head'),'chest':J('spine02____head'),'neck':J('neck01____head'),'head':J('head____head')}
for s in 'LR':
    jp.update({'uarm'+s:J(f'upperarm01.{s}____head'),'farm'+s:J(f'lowerarm01.{s}____head'),'hand'+s:J(f'wrist.{s}____head'),'fa'+s:J(f'finger3-1.{s}____head'),'fb'+s:J(f'finger3-2.{s}____head'),
      'thigh'+s:J(f'upperleg01.{s}____head'),'shin'+s:J(f'lowerleg01.{s}____head'),'foot'+s:J(f'foot.{s}____head')})
tips={'fb'+s:J(f'finger3-3.{s}____tail') for s in 'LR'}
P=T(V);JP=np.array([T(jp[b]) for b in B]);print({b:tuple(np.round(p,2)) for b,p in zip(B,JP)})
def tri(fs): return np.array([t for f in fs for t in([f[0],f[1],f[2]],[f[0],f[2],f[3]]) if len(f)==4]+[f for f in fs if len(f)==3])
def nrm(P,t):
    n=np.zeros_like(P);c=np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]])
    for k in range(3):np.add.at(n,t[:,k],c)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)
bf=[f for f,g in zip(F,G) if g=='body'];eyes=[f for f,g in zip(F,G) if g in('helper-l-eye','helper-r-eye')]
tights=[f for f,g in zip(F,G) if g=='helper-tights']
hip=JP[B.index('thighL')][1];knee=JP[B.index('shinL')][1];waist=hip+.10;hem=knee+.10
cy=lambda f:P[f].mean(0)
hem2=hem+.05
UVof={tuple(f):t for f,t in zip(F,FT)}
bs=[f for f in bf if not(hem2+.01<cy(f)[1]<waist-.03 and abs(cy(f)[0])<.24)]
sh=[f for f in tights if hem<cy(f)[1]<waist and abs(cy(f)[0])<.26]
hd=B.index('head');isH=M[:,hd]>.5
from scipy.spatial import cKDTree
ok=np.array([i for i in body if M[i].sum()>0]);KD=cKDTree(P[ok])
out=[]
def emit(name,PP,NN,WW,faces,fuv,UV):
    k=np.array([(f[i],t[i]) for f,t in zip(faces,fuv) for q in ([0,1,2],[0,2,3]) if len(f)>q[2] and f[q[2]]!=f[q[0]] for i in q]);u,inv=np.unique(k,axis=0,return_inverse=True);inv=inv.reshape(-1,3)[:,[0,2,1]]
    w=WW[u[:,0]].copy();miss=w.sum(1)==0
    if miss.any():w[miss]=M[ok[KD.query(PP[u[:,0]][miss])[1]]]
    bi=np.argsort(-w,1)[:,:4];bw=np.take_along_axis(w,bi,1);bw/=bw.sum(1,keepdims=True);uv=UV[u[:,1]].copy();uv[:,1]=1-uv[:,1];out.append((name,PP[u[:,0]],NN[u[:,0]],uv,bi,bw,inv));print(name,len(u),len(inv))
allt=tri(bf);BN=nrm(P,allt)
hs=[f for f in bs if isH[f].all()];bd=[f for f in bs if not isH[f].all()]
def flare(Q,n):
    k=np.clip((hip-.05-Q[:,1])/(hip-hem),0,1);c=np.where(Q[:,0]>0,1,-1)*.095;Q=Q.copy()
    Q[:,0]=c+(Q[:,0]-c)*(1+.24*k);Q[:,2]=Q[:,2]*(1+.24*k);a=np.arctan2(Q[:,2],Q[:,0]-c)
    Q+=n*(.0045*np.sin(a*9+Q[:,1]*14)*k+.003*np.sin(Q[:,1]*70+a*3)*(1-k))[:,None];return Q
t=tri(sh);n=nrm(P,t);Q=flare(P+n*.012,n);sn=nrm(Q,t);suv=np.stack([np.arctan2(P[:,2],P[:,0]-np.where(P[:,0]>0,1,-1)*.095)/6.2832*3.0,1-P[:,1]*2.5],1)
emit('corpo',P,BN,M,bd,[UVof[tuple(f)] for f in bd],VT);emit('bermuda',Q,sn,M,sh,sh,suv);emit('cabeca',P,BN,M,hs,[UVof[tuple(f)] for f in hs],VT)
DA='/home/claude/dl/deb/x/usr/share/makehuman/data/'
def prox(path,name,off=0.0):
    z=np.load(DA+path+'.npz');sc=[1,1,1];rows=[];on=False
    for l in open(DA+path+'.mhclo'):
        q=l.split()
        if not q or q[0]=='#':continue
        if q[0] in('x_scale','y_scale','z_scale'):i='xyz'.index(q[0][0]);sc[i]=abs(V[int(q[1])][i]-V[int(q[2])][i])/float(q[3])
        elif q[0]=='verts':on=True
        elif on:
            if q[0].lstrip('-').isdigit():rows.append(q)
            else:on=False
    X=[];W2=[]
    for q in rows:
        if len(q)==1:i=int(q[0]);X.append(V[i]);W2.append(M[i])
        else:
            i=[int(x) for x in q[:3]];w=np.array([float(x) for x in q[3:6]]);d=np.array([float(x) for x in q[6:9]])*sc if len(q)>8 else 0;X.append(w@V[i]+d);W2.append(np.clip(w@M[i],0,None))
    X=T(np.array(X));f=z['fvert'].tolist();ft=z['fuvs'].tolist();nn=nrm(X,tri([f0 if f0[3]!=f0[0] else f0[:3] for f0 in f]));emit(name,X+nn*off,nn,np.array(W2),f,ft,z['texco'])
prox('eyes/low-poly/low-poly','olhos');prox('hair/short02/short02','cabelo');prox('eyebrows/eyebrow001/eyebrow001','sobrancelha');prox('eyelashes/eyelashes01/eyelashes01','cilios')
import struct
with open('/home/claude/surf/data/body.bin','wb') as f:
    f.write(struct.pack('<ii',len(B),len(out)));f.write(JP.astype('<f4').tobytes());f.write(np.array([T(tips['fbL']),T(tips['fbR'])]).astype('<f4').tobytes())
    for n,Q,nn,c,bi,bw,tt in out:
        f.write(struct.pack('<ii',len(Q),len(tt)*3));
        for a in(Q,nn,c):f.write(a.astype('<f4').tobytes())
        f.write(bi.astype('<i4').tobytes());f.write(bw.astype('<f4').tobytes());f.write(tt.astype('<i4').tobytes())
print(B)

# texturas: pele bronzeada, relevo tirado da propria foto, cabelo, olho
from PIL import Image,ImageFilter
import cv2
O='/home/claude/surf/assets/corpo/';import os;os.makedirs(O,exist_ok=True)
a=np.asarray(Image.open(DA+'skins/textures/young_lightskinned_male_diffuse2.png').convert('RGB')).astype(np.float32)/255;b=np.asarray(Image.open(DA+'skins/textures/young_darkskinned_male_diffuse.png').convert('RGB')).astype(np.float32)/255
l=a.mean(2);hp=l-cv2.GaussianBlur(l,(0,0),7);hp2=l-cv2.GaussianBlur(l,(0,0),40)
c=a**2.2*np.array([.66,.55,.47],np.float32);lo=np.dstack([cv2.GaussianBlur(c[...,i],(0,0),70) for i in range(3)]);tg=np.array([.40,.215,.125],np.float32);c=c*(tg/np.maximum(lo,.02))**.72;c=np.clip(c*(1+.9*hp2[...,None]),0,1)**(1/2.2);Image.fromarray((c*255).astype(np.uint8)).save(O+'pele_A.img','WEBP',quality=92)
rng=np.random.default_rng(3);po=cv2.GaussianBlur(rng.random(l.shape).astype(np.float32),(0,0),1.1);po=(po-po.mean())/po.std();h=hp*9+po*.16;gx=cv2.Sobel(h,cv2.CV_32F,1,0)/8;gy=cv2.Sobel(h,cv2.CV_32F,0,1)/8;n=np.dstack([-gx,gy,np.ones_like(gx)]);n/=np.linalg.norm(n,axis=2,keepdims=True);Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).save(O+'pele_N.img','WEBP',quality=92)
def cp(src,dst,s,tint=(1,1,1)):
    im=np.asarray(Image.open(DA+src).convert('RGBA')).astype(np.float32);im[...,:3]*=np.array(tint);A=im[...,3:]/255;bl=cv2.GaussianBlur(im[...,:3]*A,(0,0),12)/np.maximum(cv2.GaussianBlur(A[...,0],(0,0),12),1e-3)[...,None];im[...,:3]=np.where(A>.05,im[...,:3],bl);Image.fromarray(np.clip(im,0,255).astype(np.uint8)).resize((s,s),Image.LANCZOS).save(O+dst+'.img','WEBP',quality=90,exact=True)
cp('hair/short02/short02_diffuse.png','cabelo_A',1024,(.62,.52,.42));cp('hair/short02/short02_normal.png','cabelo_N',1024);cp('eyes/materials/brown_eye.png','olho_A',512);cp('eyebrows/eyebrow001/eyebrow001.png','sobrancelha_A',256,(.6,.5,.4));cp('eyelashes/eyelashes01/eyelashes01.png','cilios_A',256)
