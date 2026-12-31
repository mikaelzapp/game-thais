"""Build Y-up mesh streams. LOD 3 is a per-tree portrait baked in Forward+."""
from stage_forest_017a import *
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import math
R=np.random.default_rng(120017)
catalog={}
mats={}
for src in sorted(INPUT.glob('*.json')):
    doc=load(src)
    for r in doc['rows']:catalog[r['name']]=r
    mats.update(doc['materials'])
def read(e,l):
    p=RED/(e['part']+'_'+str(l)+'.npz') if e['budget'] else INPUT/(e['part']+'.npz')
    d=np.load(p)
    v,f,u=d['v'],d['f'],d['u']
    i,j=np.unique(f,return_inverse=True)
    return v[i].astype(float),j.reshape(-1,3),u

def cut(part,mask):
    v,f,u=part
    i,j=np.unique(f[mask],return_inverse=True)
    return v[i],j.reshape(-1,3),u[mask]

def subset(part,ratio,seed):
    # Keep entire UV islands so no triangles hang in the air after reducing leaves.
    v,f,u=part
    if ratio>=1:return part
    mat=coo_matrix((np.ones(len(f)*2),(f[:,[0,1]].ravel(),f[:,[1,2]].ravel())),shape=(len(v),len(v)))
    n,ids=connected_components(mat,directed=False)
    if n<5:return part
    keep=np.random.default_rng(seed).permutation(n)[:max(3,int(ratio*n))]
    return cut(part,np.isin(ids[f[:,0]],keep))

def section(p,y):
    # Sample actual trunk edges at the chosen height, independent of vertex density.
    a=p.reshape(-1,3);b=p[:,[1,2,0]].reshape(-1,3)
    ok=(a[:,1]<y)!=(b[:,1]<y)
    a,b=a[ok],b[ok]
    q=a+(b-a)*((y-a[:,1])/(b[:,1]-a[:,1]))[:,None]
    if len(q)<3:return None
    xz=q[:,[0,2]]
    mid=(np.quantile(xz,.08,axis=0)+np.quantile(xz,.92,axis=0))*.5
    return mid,float(np.quantile(np.linalg.norm(xz-mid,axis=1),.7))*2

def clumps(centers,span,amount,l):
    r=np.random.default_rng(648+amount)
    count=min(amount,len(centers))
    centers=centers[r.choice(len(centers),count,replace=False)]
    angle=r.uniform(0,np.pi*2,count)
    wide=r.uniform(.67,1.43,count)*span
    a=np.column_stack((np.cos(angle),r.uniform(-.42,.42,count),np.sin(angle)))*wide[:,None]
    b=np.column_stack((-np.sin(angle),r.uniform(.24,1.12,count),np.cos(angle)))*wide[:,None]
    v=np.stack([centers-a-b,centers+a-b,centers+a+b,centers-a+b],1).reshape(-1,3)
    f=(np.arange(count)[:,None]*4+[0,1,2,2,3,0]).reshape(-1,3)
    u=np.array([[0,0],[1,0],[1,1],[0,1]])[f%4]
    return ('mighty_1',(v,f,u))

from functools import lru_cache
@lru_cache(None)
def pivots(origin):
    return matrices(glb(RAW/ORIG[origin])[0])

def raw_parts(name,l):
    r=catalog[name]
    parts=[]
    for e in r['levels'][min(l,len(r['levels'])-1)]:
        part=read(e,l)
        if l and len(r['groups'])>1:
            # Packs stage the LODs in parallel rows. Undo the source display offset,
            # keeping original local coordinates for every bark/leaf surface.
            m=pivots(r['origin'])
            delta=m[r['groups'][0][0]][:3,3]-m[r['groups'][l][0]][:3,3]
            part[0][:]+=delta
        mat=e['material']
        if mats[mat]['leaf'] and len(r['levels'])==1:
            ratio=[1.,.62,.28][l] if not name.startswith('mighty') else [1.,.47,.23][l]
            part=subset(part,ratio,53)
        parts.append((mat,part))
    return parts

def natural(name,l):
    r=catalog[name]
    parts=raw_parts(name,l)
    if name.startswith('mighty'):
        stem=parts[0][1][0]
        q=parts[1][1]
        centers=q[0][q[1]].mean(axis=1)
        ok=centers[:,1]>.07*np.ptp(stem[:,1])
        centers=centers[ok]
        parts[1]=clumps(centers,[3.3,4.05,5.55][l],[3200,1380,640][l],l)
    if name in PH:
        centers=np.load(INPUT/(name+'_clusters.npy'))
        size=np.ptp(centers[:,1])
        parts.append(clumps(centers,size*[.055,.072,.1][l],[1450,570,200][l],l))
    if name in ['ancient','big']:
        p=parts[-1][1][0]
        y=(p[:,1]-p[:,1].min())/np.ptp(p[:,1])
        centers=p[y>(.12 if name=='ancient' else .39)]
        span=np.ptp(p[:,1])*(.079 if name=='ancient' else .063)
        parts.append(clumps(centers,span*[1,1.35,1.62][l],[2150,930,480][l],l))
    return parts

def anchor(parts,name):
    v=np.concatenate([p[0] for _,p in parts])
    log=name in ('grove_33','grove_83')
    base=float(v[:,1].min());h=float(np.ptp(v[:,1]))
    if name=='ancient':base+=h*.071
    if name=='cave':base+=h*.135
    if name=='big':base+=h*.022
    h=float(v[:,1].max()-base)
    if log:return np.array([v[:,0].mean(),base,v[:,2].mean()]),h,h*.85
    p=np.concatenate([v[f] for mat,(v,f,u) in parts if not mats[mat]['leaf'] or name.startswith('birch')])
    frac=.136 if name in ('big','ancient') else .056
    sample=section(p,base+h*frac)
    if sample is None:sample=section(p,base+.145*h)
    c,d=sample if sample is not None else (v[v[:,1]<base+.075*h][:,[0,2]].mean(axis=0),.04*h)
    if name=='cave':c=np.array([-.68,-5.6]);d=2.65
    if name=='oakscan':c=np.array([-.075,.12]);d=.83
    return np.array([c[0],base,c[1]]),h,d

def build(name):
    r=catalog[name]
    parts=natural(name,0)
    orig,h,d=anchor(parts,name)
    standard={'oakscan':46.,'cave':52.,'ancient':56.,'big':34.,'mighty_1':51.,'mighty_2':37.,'mighty_3':32.}.get(name,h)
    islog=name in ('grove_33','grove_83')
    bush=name in ('grove_15','grove_18','grove_42','grove_75','grove_85')
    ratio=d/h
    if name in ('oakscan','cave'):ratio=.146
    if not islog and not bush:ratio=np.clip(ratio,.021,.17 if name in ('ancient','big','cave','oakscan') else .102)
    if name=='ancient':ratio=.163
    if name.startswith('mighty'):ratio=.122
    if name.startswith('birch'):ratio=min(ratio,.038)
    if not np.isfinite(orig).all():raise ValueError(name)
    levels=[]
    for l in range(3):
        ps=parts if not l else natural(name,l)
        out=[]
        for mat,(v,f,u) in ps:
            v=(v-orig)/h
            if name in ('oakscan','cave'):
                v*=ratio/(d/h)
                if name=='cave':v[:,1]*=1.12
            if name=='ancient' and not mats[mat]['leaf']:
                squeeze=.82+.18*np.clip((v[:,1]-.17)/.16,0,1)
                v[:,[0,2]]*=squeeze[:,None]
            if name=='cave':
                # Draw cut upper edges of the two scanned stems into the graft.
                t=np.clip((v[:,1]-.105)/.081,0,1)
                v[:,0]=v[:,0]*(1-.74*t)-.006*t
                v[:,2]=v[:,2]*(1-.74*t)+.027*t
            if name=='oakscan':
                t=np.clip((v[:,1]-.196)/.092,0,1)
                v[:,0]=v[:,0]*(1-.63*t)-.029*t
                v[:,2]=v[:,2]*(1-.63*t)-.021*t
            if name.startswith('mighty') and not mats[mat]['leaf']:
                flare=np.clip((.27-v[:,1])/.195,0,1)
                v[:,[0,2]]*=1+flare[:,None]*(np.clip(.122*h/d,1.,2.9)-1.)
            out.append((mat,(v*standard,f,u)))
        if name in ('oakscan','cave'):
            # Graft a complete branching crown into the lower scan. The tapered collar
            # overlaps the bole below its top. Shared moss and bark noise mask the join.
            donor='oak_06' if name=='oakscan' else 'oak_05'
            src=natural(donor,l)
            a,b,c=anchor(natural(donor,0),donor)
            for mat,(v,f,u) in src:
                q=(v-a)/b
                q[:,1]=.102+q[:,1]*.898
                w=np.clip((.425-q[:,1])/.243,0.,1.)
                if not mats[mat]['leaf']:
                    rad=np.linalg.norm(q[:,[0,2]],axis=1)
                    q[:,[0,2]]*=1+(w*np.clip(.070/np.maximum(rad,.025)-1,0,2.5))[:,None]
                if name=='cave':
                    t=np.clip((q[:,1]-.102)/.063,0,1)
                    q[:,[0,2]]*= (.17+.83*t)[:,None]
                    q[:,2]+=.029*w
                if name=='oakscan':q[:,0]-=.017*w
                if not mats[mat]['leaf']:
                    joint='graft_'+name
                    mats[joint]=mats[mat]
                    mat=joint
                out.append((mat,(q*standard,f,u)))
        levels.append(out)
    return levels,float(standard),float(ratio*standard),'log' if islog else ('shrub' if bush else 'tree')

def packed(file,parts):
    surfaces=[]
    for mat,(v,f,u) in parts:
        p=v[f]
        n=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
        ok=np.linalg.norm(n,axis=1)>1e-10
        n=n[ok];f=f[ok];u=u[ok]
        if not len(f):raise ValueError(mat)
        normals=np.zeros_like(v)
        for i in range(3):np.add.at(normals,f[:,i],n)
        normals/=np.maximum(np.linalg.norm(normals,axis=1)[:,None],1e-12)
        normals[np.linalg.norm(normals,axis=1)<.1]=[0,1,0]
        # Godot expects clockwise triangles. All vertex streams are little endian.
        ofs=file.tell()
        ids=f[:,::-1].ravel()
        for buf in [v[ids],normals[ids],u[:,::-1]]:
            assert np.isfinite(buf).all()
            file.write(np.asarray(buf,dtype='<f4').tobytes())
        surfaces.append([mat,ofs,len(f)])
    return surfaces

def export():
    variants={}
    used=set()
    for name in catalog:
        levels,h,d,kind=build(name)
        p=OUT/(name+'.bin')
        with p.open('wb') as buf:lods=[packed(buf,q) for q in levels]
        for lod in lods:used.update(a[0] for a in lod)
        v=np.concatenate([p[0] for _,p in levels[0]])
        dims=np.ptp(v,axis=0)
        rec=dict(tag=catalog[name]['tag'],origin=catalog[name]['origin'],groups=catalog[name]['groups'],kind=kind,height=h,diam=d,bounds=[v.min(0).tolist(),v.max(0).tolist()],lods=lods,sha256=digest(p))
        if name in ['grove_3','grove_9','grove_12','grove_18']:
            # Attachment points are vertices of real branch triangles. Keep them distinct.
            p=levels[0][0][1][0]
            candidates=p[(p[:,1]>.32*h)&(p[:,1]<.67*h)&(np.linalg.norm(p[:,[0,2]],axis=1)>.11*h)]
            ids=R.choice(len(candidates),min(len(candidates),300),replace=False)
            sockets=[]
            for q in candidates[ids]:
                if all(np.linalg.norm(q-a)>.055*h for a in sockets):sockets.append(q)
                if len(sockets)>=34:break
            rec['sockets']=np.array(sockets).tolist()
        variants[name]=rec
        print(name,kind,round(h,2),round(d,2),[sum(a[2] for a in l) for l in lods],flush=True)
    materials={k:mats[k] for k in sorted(used)}
    paths={v for m in materials.values() for v in m.values() if isinstance(v,str)}
    for p in OUT.glob('maps/*.png'):
        settings(p)
    save(CONF/'manifest_017a.json',dict(version='01.7A',island='nomade',policy=digest(LOCK),variants=variants,materials=materials,maps={p:digest(OUT/p) for p in sorted(paths)}))
    print('PASS library',len(variants),len(paths))

def settings(p):
    target=Path(str(p)+'.import')
    if target.exists():return
    channel='normal' if p.name.endswith('_normal.png') else 'color'
    template=OUT.parent/'reborn/shrub_03'/('shrub_03_'+channel+'.png.import')
    params=template.read_text().split('[params]')[1]
    if not p.name.endswith('_leaf.png'):params=params.replace('fix_alpha_border=true','fix_alpha_border=false').replace('preserve_alpha_test_coverage=true','preserve_alpha_test_coverage=false')
    target.write_text('[remap]\nimporter="texture"\n\n[params]'+params)
if __name__=='__main__':export()
