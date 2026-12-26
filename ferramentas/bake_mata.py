# plantas, pedras e chao escaneados (Poly Haven / ambientCG, CC0) -> malhas compactas e texturas webp (.img)
import numpy as np,glob,os,struct,sys
from PIL import Image
P='/home/claude/dl/unity-nature-pbr-asset-library/UnityProject_AssetLibrary/Assets/AssetLibrary/';O='/home/claude/surf/assets/mata/';os.makedirs(O,exist_ok=True)
def obj(p):
    V=[];T=[];N=[];G={};g='x'
    for l in open(p):
        if l.startswith('v '):V.append(l.split()[1:4])
        elif l.startswith('vt'):T.append(l.split()[1:3])
        elif l.startswith('vn'):N.append(l.split()[1:4])
        elif l.startswith('o '):g=l.split()[1]
        elif l.startswith('f '):G.setdefault(g,[]).append([[int(k or 0) for k in (q.split('/')+['',''])[:3]] for q in l.split()[1:4]])
    return np.array(V,float),np.array(T,float),np.array(N,float),{k:np.array(f) for k,f in G.items()}
def mesh(V,T,N,F,center=True):
    k=F.reshape(-1,3)-1;u,inv=np.unique(k,axis=0,return_inverse=True);p=V[u[:,0]];t=T[u[:,1]].copy() if len(T) else np.zeros((len(u),2));tr=inv.reshape(-1,3)
    if len(N) and u[:,2].min()>=0:n=N[u[:,2]]
    else:
        c=np.cross(p[tr[:,1]]-p[tr[:,0]],p[tr[:,2]]-p[tr[:,0]]);n=np.zeros_like(p)
        for q in range(3):np.add.at(n,tr[:,q],c)
        n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;t[:,1]=1-t[:,1]
    if center:p=p-np.array([(p[:,0].min()+p[:,0].max())/2,p[:,1].min(),(p[:,2].min()+p[:,2].max())/2])
    return p,n,t,inv.reshape(-1,3)[:,[0,2,1]]
def save(n,L):
    with open(O+n+'.bin','wb') as f:
        f.write(struct.pack('<i',len(L)))
        for p,nn,t,i in L:f.write(struct.pack('<ii',len(p),i.size)+p.astype('<f4').tobytes()+nn.astype('<f4').tobytes()+t.astype('<f4').tobytes()+i.astype('<i4').tobytes())
def tex(src,dst,s,q=88):
    im=Image.open(src);im=im.convert('RGBA' if im.mode in('RGBA','LA','P') else 'RGB').resize((s,s),Image.LANCZOS);im.save(O+dst+'.img','WEBP',quality=q,method=4)
rng=np.random.default_rng(1)
if __name__=='__main__':
    for d,n,mx in(('Plants','shrub_sorrel_01',4),('Plants','fern_02',3),('Plants','shrub_03',4),('Plants','periwinkle_plant',3),('Plants','shrub_04',1),('Rocks','rock_moss_set_01',4),('Rocks','namaqualand_boulder_02',1)):
        V,T,N,G=obj(P+f'Models/{d}/{n}/{n}.obj');L=[mesh(V,T,N,F) for F in list(G.values())[:mx]];save(n,L)
        for p,_,_,i in L:print(n,len(i),'tri tam',np.round(np.ptp(p,axis=0),2))
        for s in('Albedo','Normal'):
            f=[x for x in glob.glob(P+f'Models/{d}/{n}/Textures/*_{s}.*') if not x.endswith('meta')][0];tex(f,n+'_'+s[0],1024 if s=='Albedo' else 512)
    for n,s in(('Sand/aerial_beach_01',1024),('Sand/sand_01',1024),('Sand/coast_sand_01',1024),('Grass/aerial_grass_rock',1024),('Rock/Rock064',1024),('Rock/aerial_rocks_02',1024),('Bark/palm_tree_bark',512),('Ground/forrest_ground_01',1024)):
        for k in('Albedo','Normal'):
            f=glob.glob(P+f'Materials/{n.split("/")[0]}/**/{n.split("/")[1]}_{k}.jpg',recursive=True)
            if f:tex(f[0],n.split('/')[1]+'_'+k[0],s);print(n,k,Image.open(f[0]).size)
            else:print('FALTA',n,k)
    # arvores inteiras so para fotografar (impostores), ficam fora do jogo
    os.makedirs('/tmp/imp',exist_ok=True);o2=O;O='/tmp/imp/'
    for n in('tree_small_02','searsia_lucida','searsia_burchellii'):
        V,T,N,G=obj(P+f'Models/Trees/{n}/{n}.obj');a=np.concatenate(list(G.values())).reshape(-1,3)[:,0]-1;c=(V[a].min(0)+V[a].max(0))/2;c[1]=V[a].min(0)[1];V=V-c;L=[mesh(V,T,N,F,False) for F in G.values()];save(n,L);print(n,[len(x[3]) for x in L],list(G),np.round(np.ptp(V,axis=0),2))
        for f in glob.glob(P+f'Models/Trees/{n}/Textures/*_Albedo.*'):
            if not f.endswith('meta'):tex(f,os.path.basename(f).rsplit('_',1)[0],1024)
