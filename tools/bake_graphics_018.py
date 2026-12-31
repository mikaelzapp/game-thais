"""Cook only local data textures and the litter seed table, never the world."""
from import_forest_017a import ROOT,OUT,CONF,load,save,digest
from nomade_ground import xx,zz,yy,sx,sz,terrain,shore,reserved,water,water_idx,smooth
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from pathlib import Path
import numpy as np
import json
D=ROOT/'assets/nomade/graphics'
D.mkdir(exist_ok=True,parents=True)
R=np.random.default_rng(120018)
old=load(OUT.parent/'reborn/objects.json')
rows=load(OUT/'instances.json')
models=load(CONF/'manifest_017a.json')['variants']
# Convex crowns in metres. Decay is sampled in both editor and game from the same centres.
sources={}
for i,(key,var,x,y,z,a,s,h) in enumerate(old[:3114]):
    if i<1271:sources['b'+str(i)]=[x,z,min(8.,max(.74,h*.222)),0,round(h,3)]
    else:sources['b'+str(i)]=[x,z,max(.72,h*1.18+.33),2,h]
for name,x,y,z,yaw,k,h,d,uid,kind in rows:
    if kind!='tree':continue
    v=models[name]
    span=np.ptp(v['bounds'],axis=0)
    radius=np.sqrt(span[0]*span[2])*.46*k
    conifer=name.startswith('fir_') or name in ('grove_35','grove_37','grove_39','grove_45','grove_48','grove_51')
    sources['f'+uid]=[x,z,round(float(np.clip(radius,.68,20)),3),int(not conifer),h]
save(D/'sources.json',sources)
# Sun exposure, slope, continuous humidity and exclusion. Derive fresh-water clearance
# from the actual hydrology triangles, never an ellipse fitted to the lake.
def grain(shape,scale):
    v=gaussian_filter(R.standard_normal(shape),scale,mode='wrap')
    return v/v.std()
slope=np.hypot(sx,sz)
light=np.clip((.68+.54*sx-.33*sz)/np.sqrt(1+slope**2),0,1)
damp=np.clip(.17+.58*np.exp(-shore/9)+.3*(1-light)+.08*grain(yy.shape,9)+.04*grain(yy.shape,3),0,1)
block=(shore<1.35)|(reserved<1.2)|(yy<1.1)
def pack(file,*channels):
    im=np.stack(channels,axis=2)
    (np.clip(im,0,1)*255+.5).astype('u1').tofile(D/file)
pack('land.bin',damp,smooth(.04,.63,slope),light,block)
# Periodic gradients, two independent water wave fields and a distribution of thin needles.
n=512
noise=sum(grain((n,n),v)/2**i for i,v in enumerate([19,9,4,2,1]))
a,b=np.gradient(noise)
c,d=np.gradient(grain((n,n),4))
pack('waves.bin',.5+a*.85,.5+b*.85,.5+c*.67,.5+d*.67)
needles=np.zeros((n,n))
for x,y,r,t in R.uniform(size=(5100,4)):
    length=(.014+.054*r)*n
    q=np.arange(int(length))
    u=(x*n+np.cos(6.28*t)*q).astype(int)%n
    v=(y*n+np.sin(6.28*t)*q+.002*q*q).astype(int)%n
    needles[u,v]=.35+.65*r
pack('noise.bin',.5+noise*.165,.5+.16*grain((n,n),1.6),.5+.16*grain((n,n),12),needles)
rocks=old[1271:3114]
rock_tree=cKDTree([[r[2],r[4]] for r in rocks])
litter=[]
for uid,(x,z,r,kind,h) in sources.items():
    if kind==2 or h<5:continue
    for i in range(8 if h>14 else 4):
        theta=R.random()*6.283
        dist=R.uniform(.19,.94)*r
        u,v=x+dist*np.cos(theta),z+dist*np.sin(theta)
        a,b=int(v+250),int(u+300)
        if not (0<=a<500 and 0<=b<600) or block[a,b]:continue
        if any(np.hypot(u-rocks[j][2],v-rocks[j][4])<rocks[j][7]*1.15+.26 for j in rock_tree.query_ball_point((u,v),6)):continue
        y,dx,dz=terrain(np.asarray(u),np.asarray(v))
        if np.hypot(dx,dz)>.46:continue
        typ=int(R.choice([0,1,2,3],p=[.35,.25,.37,.03] if not kind else [.01,.12,.26,.61]))
        litter.append([uid,typ,*[round(float(f),4)for f in [u,y,v,R.random()*6.28,R.uniform(.63,1.25),dx,dz]]])
save(D/'litter.json',litter)
save(ROOT/'resources/nomade/graphics/fields.json',{f.name:digest(f)for f in sorted(D.iterdir()) if f.suffix in ['.json','.bin']})
print('CP02 trees',sum(q[3]!=2 for q in sources.values()),'rock masks',len(rocks),'scatter',len(litter),'seed 120018')
