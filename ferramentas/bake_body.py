import json,numpy as np
D='/home/claude/dl/mh/makehuman/data/'
V=[];F=[];G=[];g=''
for l in open(D+'3dobjs/base.obj'):
    if l.startswith('v '):V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('g '):g=l.split()[1]
    elif l.startswith('f '):F.append([int(x.split('/')[0])-1 for x in l.split()[1:]]);G.append(g)
V=np.array(V);G=np.array(G)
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
bs=[f for f in bf if not(hem2+.01<cy(f)[1]<waist-.03 and abs(cy(f)[0])<.24)]
sh=[f for f in tights if hem<cy(f)[1]<waist and abs(cy(f)[0])<.26]
hd=B.index('head');isH=M[:,hd]>.5;eyeY=P[[i for f in eyes for i in f]][:,1].mean();eyeZ=P[[i for f in eyes for i in f]][:,2].max();topY=P[body,1].max()
def scalp(f):
    x,y,z=cy(f);fy=(y-eyeY)/(topY-eyeY)
    front=z>eyeZ-.075
    return isH[f].all() and ((front and fy>.60) or (not front and y>eyeY-.055+.0*z and not(z>eyeZ-.105 and y<eyeY+.02)))and not(abs(x)>.066 and y<eyeY+.015 and z>eyeZ-.14)
hair=[f for f in bf if scalp(f)]
out=[]
def part(fs,col,off=0,fl=None,name=''):
    t=tri(fs);n=nrm(P,t);u=np.unique(t);m=np.full(len(P),-1);m[u]=np.arange(len(u));Q=P[u]+n[u]*(off if np.isscalar(off) else off[u][:,None])
    if fl is not None:Q=fl(Q,n[u])
    w=M[u].copy();
    miss=w.sum(1)==0
    if miss.any():
        from scipy.spatial import cKDTree
        ok=np.array([i for i in body if M[i].sum()>0]);w[miss]=M[ok[cKDTree(P[ok]).query(P[u][miss])[1]]]
    bi=np.argsort(-w,1)[:,:4];bw=np.take_along_axis(w,bi,1);bw/=bw.sum(1,keepdims=True)
    tt=m[t][:,[0,2,1]];nn=nrm(Q,m[t]);c=np.array([col(q) for q in Q]);out.append((name,Q,nn,c,bi,bw,tt));print(name,len(u),len(tt))
rng=np.random.default_rng(2)
def skin(q):return (1,1,1,0)
def flare(Q,n):
    k=np.clip((hip-.05-Q[:,1])/(hip-hem),0,1);c=np.where(Q[:,0]>0,1,-1)*.095
    Q=Q.copy();Q[:,0]=c+(Q[:,0]-c)*(1+.20*k);Q[:,2]=Q[:,2]*(1+.20*k);Q+=n*(.004*np.sin(Q[:,0:1]*90+Q[:,1:2]*25));return Q
hs=[f for f in bs if isH[f].all()];bd=[f for f in bs if not isH[f].all()]
part(bd,skin,0,name='corpo');part(sh,lambda q:(1,1,1,.25),.012,flare,name='bermuda')
part(hs,skin,0,name='cabeca');part(eyes,lambda q:(1,1,1,.75 if q[2]<eyeZ-.0025 else 1.0),0,name='olhos')
ho=np.zeros(len(P));ho[np.unique([i for f in hair for i in f])]=.016
edge=np.unique([i for f in bf if not scalp(f) for i in f]);ho[edge]=.001;ho*=(1+.5*rng.normal(size=len(P)))
part(hair,lambda q:(1,1,1,.5),ho,name='cabelo')
import struct
with open('/home/claude/surf/data/body.bin','wb') as f:
    f.write(struct.pack('<ii',len(B),len(out)));f.write(JP.astype('<f4').tobytes());f.write(np.array([T(tips['fbL']),T(tips['fbR'])]).astype('<f4').tobytes())
    for n,Q,nn,c,bi,bw,tt in out:
        f.write(struct.pack('<ii',len(Q),len(tt)*3));
        for a in(Q,nn,c[:,3],):f.write(a.astype('<f4').tobytes())
        f.write(bi.astype('<i4').tobytes());f.write(bw.astype('<f4').tobytes());f.write(tt.astype('<i4').tobytes())
print(B)
