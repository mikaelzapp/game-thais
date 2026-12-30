"""Bake a local render sidecar against the immutable physical triangles. No writes to generated."""
import hashlib
import json
import zlib
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from refine_hydrology import topo

ROOT=Path(__file__).resolve().parents[1]
CONF=ROOT/'resources/nomade/reborn'
OUT=ROOT/'assets/nomade/reborn'
SOURCE=ROOT/'generated/snapshots/v001/nomade'
WATER=ROOT/'generated/hydrology/v001/nomade'
FLORA=ROOT/'generated/vegetation/v001/nomade'
R=np.random.default_rng(1200107)
X,Z=600,500
raw=np.fromfile(SOURCE/'top.bin','<f4').reshape(65,97,3)
wet=np.fromfile(SOURCE/'wet.bin','u1').reshape(65,97)
world=json.loads((SOURCE.parent/'manifest.json').read_text(encoding='utf8'))
island=next(i for i in world['islands'] if i['id']=='nomade')
assert island['seed']==12001 and world['resolution']==32 and island['width']==X and island['depth']==Z
bank=json.loads((CONF/'manifest_017.json').read_text())['assets']
base={a['id']:a for a in json.loads((CONF.parent/'allowed_assets.json').read_text())['assets']}
def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def smooth(a,b,v):
    t=np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


def noise(k):
    v=gaussian_filter(R.standard_normal((Z,X)),k)
    return v/v.std()


def sample(field,x,z):
    return map_coordinates(field,[z+249.5,x+299.5],order=1,mode='nearest')


def triangles():
    samples,indices=topo(32,0)
    q=samples[indices]
    for iz in range(2):
        for ix in range(3):
            c=q+[ix*32,iz*32]
            tx,tz=c[:,:,0],c[:,:,1]
            yield raw[tz,tx].astype(float)


def terrain(x,z):
    # Match the diagonal of every LOD0 cell, including each chunk's edge fans.
    gx=(x+300)/6.25
    gz=(z+250)/7.8125
    ix=np.clip(np.floor(gx).astype(int),0,95)
    iz=np.clip(np.floor(gz).astype(int),0,63)
    u,v=gx-ix,gz-iz
    flip=flips[iz,ix]
    u=np.where(flip,1-u,u)
    left=ix+flip
    right=ix+1-flip
    h=raw[:,:,1]
    a,b,c,d=h[iz,left],h[iz,right],h[iz+1,left],h[iz+1,right]
    top=u+v<=1
    y=np.where(top,a+u*(b-a)+v*(c-a),d+(1-u)*(c-d)+(1-v)*(b-d))
    sx=np.where(top,b-a,d-c)/6.25*np.where(flip,-1.,1.)
    sz=np.where(top,c-a,d-b)/7.8125
    return y,sx,sz


flips=np.zeros((64,96),int)
for mesh in triangles():
    lo=mesh.min(1)
    assert (np.ptp(mesh[:,:,0],axis=1)<=6.251).all()
    corner=((mesh[:,:,0]==lo[:,0,None]) & (mesh[:,:,2]==lo[:,2,None])).any(1)
    ix=np.rint((lo[:,0]+300)/6.25).astype(int)
    iz=np.rint((lo[:,2]+250)/7.8125).astype(int)
    flips[iz[~corner],ix[~corner]]=0
    high=mesh.max(1)
    opposite=((mesh[:,:,0]==high[:,0,None]) & (mesh[:,:,2]==high[:,2,None])).any(1)
    flips[iz[corner & opposite],ix[corner & opposite]]=1
for mesh in triangles():
    p=mesh.mean(1)
    assert np.max(abs(terrain(p[:,0],p[:,2])[0]-p[:,1]))<.0002

# Exact footprint of the fresh water triangles at 25 cm resolution, plus a dry safety margin.
water=np.fromfile(WATER/'water.bin','<f4').reshape(-1,3)
water_idx=json.loads((WATER/'index.json').read_text())['index']
mask=Image.new('L',(X*4,Z*4))
draw=ImageDraw.Draw(mask)
for key,groups in water_idx.items():
    if not key.endswith('_0'):continue
    start,count=groups['fresh']
    for tri in water[start:start+count].reshape(-1,3,3):
        draw.polygon([((x+300)*4,(z+250)*4) for x,y,z in tri],fill=1)
shore=distance_transform_edt(np.asarray(mask)==0)[2::4,2::4]/4
zz,xx=np.mgrid[:Z,:X].astype(float)
zz-=249.5
xx-=299.5
yy,sx,sz=terrain(xx,zz)
reserved=np.full_like(xx,1e3)
for m in island['markers']:
    reserved=np.minimum(reserved,np.hypot(xx-m['x'],zz-m['z'])-m['radius'])
bank_edge=(1-smooth(1,13,shore))*smooth(23.5,25.1,yy)
safe=(yy>1.1)&(reserved>1.6)&(shore>1.65)&(sx*sx+sz*sz<.34)
forest=smooth(-.65,1.35,noise(19)+.42*noise(6)+.6*bank_edge)
forest*=smooth(1,10,yy)*smooth(.5,12,reserved)
meadow=smooth(-1.35,.92,.78*noise(15)+.65*noise(5)+.29*noise(1.4)+.35)
placement=[]
occupied=np.zeros((Z,X),float)
canopy=np.zeros_like(xx)
shade=np.zeros_like(xx)
def mark(x,z,r,target):
    x0=max(0,int(x+300-r))
    x1=min(X,int(x+301+r))
    z0=max(0,int(z+250-r))
    z1=min(Z,int(z+251+r))
    a=np.s_[z0:z1,x0:x1]
    target[a]=np.maximum(target[a],1-smooth(.08*r,r,np.hypot(xx[a]-x,zz[a]-z)))


def candidates(weight,n,jitter=.49):
    w=np.where(safe,weight,0).ravel()
    ids=R.choice(len(w),size=n,p=w/w.sum())
    x=xx.ravel()[ids]+R.uniform(-jitter,jitter,n)
    z=zz.ravel()[ids]+R.uniform(-jitter,jitter,n)
    y,gx,gz=terrain(x,z)
    keep=(y>.95)&(sample(shore,x,z)>1.22)&(sample(reserved,x,z)>1.)&(gx*gx+gz*gz<.36)
    return np.column_stack([x[keep],y[keep],z[keep]])


def reference(aid,v):
    if aid in bank:return bank[aid]['variants'][v]['height_m']
    return base[aid]['lods'][0]['height_m']


def place(aid,var,p,h,angle=None):
    yaw=R.random()*np.pi*2 if angle is None else angle
    scale=h/reference(aid,var)
    assert .01<scale<12 and .012<h<=28
    placement.append([aid,int(var),*[round(float(a),5) for a in (*p,yaw,scale,h)]])


# Keep the original tree anchors and assign the old-growth canopy with uniform scale.
data=np.fromfile(FLORA/'instances.bin','<f4').reshape(-1,7)
old=json.loads((FLORA/'index.json').read_text())['index']
trees=np.concatenate([data[s:s+n] for k,g in old.items() if k.endswith('_0_coarse')
                      for species,(s,n) in g.items() if species in ('pine','oak')])
assert len(trees)==354 and np.max(abs(terrain(trees[:,0],trees[:,2])[0]-trees[:,1]))<.002
tree_points=[]
def tree(p,stage,angle=None):
    x,y,z=p
    if stage==0:
        aid='pine_sapling_small'
        h=R.uniform(.77,2.65)
    elif stage==1:
        aid='fir_sapling_medium'
        h=R.uniform(3.4,9.6)
    else:
        aid=R.choice(['pine_tree_01','fir_tree_01'],p=[.58,.42])
        h=R.uniform(10.4,17.8) if R.random()>.35 else R.uniform(18,27.9)
    place(str(aid),R.integers(3) if stage<2 else 0,p,h,angle)
    mark(x,z,.95+h*.19,occupied)
    mark(x,z,1.25+h*.4,canopy)
    mark(x,z,.70+h*.136,shade)
    tree_points.append(p)


for p in trees:
    tree(p[:3],2 if R.random()<.84 else 1,p[3])
for count,stage in [(158,2),(294,1),(465,0)]:
    pts=candidates((.015+forest**2+bank_edge*.54)*(1-occupied),count*5)
    placed=0
    for p in pts:
        x,y,z=p
        if occupied[int(z+250),int(x+300)]>.14:continue
        tree(p,stage)
        placed+=1
        if placed==count:break
print('Trees',len(tree_points),'ancient',sum(p[-1]>=18 for p in placement))
tree_count=len(placement)
# Outcrops include an irregular skirting of smaller rocks around the large stones.
stone_count=0
stone_points=[]
def stone(p,aid,h):
    global stone_count
    var=R.integers(len(bank[aid]['variants']))
    natural=reference(aid,var)
    h=min(h,4.4*natural)
    place(aid,var,p,h)
    mark(p[0],p[2],h*1.28+.35,occupied)
    mark(p[0],p[2],h*1.75+.45,shade)
    stone_count+=1
    stone_points.append(p)


outcrops=candidates((forest*.36+smooth(.08,.32,sx*sx+sz*sz)+.11+bank_edge*7)*(1-occupied),330)
for p in outcrops:
    x,y,z=p
    if occupied[int(z+250),int(x+300)]>.29:continue
    h=min(R.uniform(.68,3.35),reserved[int(z+250),int(x+300)]*.55)
    if h<.45:continue
    stone(p,'rock_moss_set_01',h)
    for j in range(R.integers(2,8)):
        angle=R.uniform(-np.pi,np.pi)
        dx,dz=np.array([np.sin(angle),np.cos(angle)])*R.uniform(.56,2.8)*h
        a,b=x+dx,z+dz
        i,k=int(b+250),int(a+300)
        if not (0<=i<Z and 0<=k<X and safe[i,k]) or occupied[i,k]>.80:continue
        y2,gx,gz=terrain(np.array([a]),np.array([b]))
        if y2[0]>1 and gx[0]**2+gz[0]**2<.35:
            stone([a,y2[0],b],'rock_moss_set_02' if j%3 else 'rock_07',R.uniform(.13,.69)*h)
# Shoreline stones can straddle the water, plants cannot.
near=(shore>0)&(shore<4.6)&(yy>24.7)&(yy<26.7)&(reserved>2)
idx=R.choice(np.flatnonzero(near),225)
x=xx.ravel()[idx]+R.uniform(-.48,.48,len(idx))
z=zz.ravel()[idx]+R.uniform(-.48,.48,len(idx))
for j,p in enumerate(np.column_stack([x,terrain(x,z)[0],z])):
    stone(p,'rock_07' if j%3 else 'rock_moss_set_02',R.uniform(.09,.52))
# Irregular shallow outcrops break the elliptical silhouette without changing water or ground.
original_state=R.bit_generator.state
for azimuth,length,width,peak in [(-2.9,8,3.2,2.3),(-2.26,5,2,1.6),(-1.22,9,3,2.3),
                                  (-.62,4,2,1.2),(.18,10,4.5,2.8),(1.0,5,3,1.65),
                                  (1.94,11.5,3.7,2.7),(2.53,5.5,2.8,1.5)]:
    outward=np.array([np.cos(azimuth),np.sin(azimuth)])
    edge=np.array([37.5,-54.6875])+outward*[30.45,23.65]
    axis=outward+np.array([-outward[1],outward[0]])*.4
    for k in range(int(length*3)):
        t=R.random()
        lateral=(R.random()-.5)*width*(1.4-t)
        a,b=edge-axis*(length*t-1.15)+np.array([-axis[1],axis[0]])*lateral
        y=float(terrain(np.array([a]),np.array([b]))[0][0])
        h=peak*(1-t*.63)*R.uniform(.48,1.1)
        if k%3==0:h*=.42
        stone([a,y,b],'rock_moss_set_01' if h>.91 else 'rock_moss_set_02',h)
R.bit_generator.state=original_state
print('Rocks',stone_count)
understory=np.clip(canopy*.96+forest*.36,0,1)
for aid,count,low,high,weight in [
    ('shrub_03',2150,.48,1.47,.035+understory**2+bank_edge*2),
    ('weed_plant_02',3750,.085,.34,.18+understory+bank_edge*3),
    ('fern_02',2800,.31,1.06,.025+understory**2+bank_edge*1.5),
    ('shrub_01',670,.55,1.56,.04+understory+bank_edge),
    ('flower_heliophila',1200,.17,.49,.12+meadow*(1-forest)),
    ('flower_empodium',930,.16,.43,.13+meadow*(1-forest)),
    ('grass_medium_02',2400,.61,1.43,.015+bank_edge*6+meadow*.16)]:
    pts=candidates(weight*(1-occupied)**3,count)
    for p in pts:
        variant=R.integers(len(bank[aid]['variants'])) if aid in bank else 0
        place(aid,variant,p,R.uniform(low,high))
print('Understory',len(placement)-stone_count-tree_count)
coverage=meadow*(1-.8*understory)*(1-shade*.95)
coverage=np.clip(coverage+bank_edge*.57,0,1)
coverage*=smooth(.7,4.5,reserved)*smooth(.9,3.8,yy)
zone=np.stack([coverage,understory,bank_edge,shade],axis=-1)
# A linear runtime mask, not an albedo image.
(OUT/'zones.bin').write_bytes(np.rint(zone*255).clip(0,255).astype('uint8').tobytes())

# Compact independent DEFLATE blocks allow the engine to unpack only visible 12 m cells.
# Each row is the Godot transform and four custom floats. Prefixes are random, nested subsets.
cells=[]
total=0
size=12
with (OUT/'meadow.bin').open('wb') as output:
    for z0 in range(-250,250,size):
        zx=np.s_[z0+250:z0+250+size,:]
        if not safe[zx].any():continue
        n=int(size*X*7.9)
        x=R.uniform(-300,300,n)
        z=R.uniform(z0,z0+size,n)
        y,gx,gz=terrain(x,z)
        dist=sample(shore,x,z)
        limit=sample(reserved,x,z)
        c=sample(coverage,x,z)
        occ=sample(occupied,x,z)
        dry=(dist>1.14)&(y>1.2)&(limit>.9)&(gx*gx+gz*gz<.38)
        dry&=(R.random(n)<(.97-.89*occ)*(.34+.66*smooth(1.2,4.,y)))
        x,y,z,gx,gz,c=[a[dry] for a in (x,y,z,gx,gz,c)]
        theta=R.uniform(0,np.pi*2,len(x))
        co,si=np.cos(theta),np.sin(theta)
        buf=np.zeros((len(x),16),'<f4')
        buf[:,0]=co
        buf[:,2]=si
        buf[:,3]=x
        buf[:,5]=1
        buf[:,7]=y-.008
        buf[:,8]=-si
        buf[:,10]=co
        buf[:,11]=z
        buf[:,12]=gx
        buf[:,13]=gz
        buf[:,14]=c
        buf[:,15]=R.random(len(x))
        column=((x+300)//size).astype(int)
        for i in np.unique(column):
            block=buf[column==i]
            count=len(block)
            data=zlib.compress(block.tobytes(),2)
            cells.append([int(i*size-294),round(float(np.mean(block[:,7])),3),z0+6,
                          output.tell(),len(data),count])
            output.write(data)
            total+=count
print('Tufts',total,'cells',len(cells),'max field',coverage.max())
(OUT/'objects.json').write_text(json.dumps(placement,separators=(',',':'))+'\n',newline='\r\n')
links=[OUT/'objects.json',OUT/'meadow.bin',OUT/'zones.bin',CONF/'manifest_017.json',SOURCE/'top.bin',SOURCE/'wet.bin',
       FLORA/'instances.bin',WATER/'water.bin',WATER/'wetness.bin',WATER/'index.json']
report=dict(version='01.7',objects=len(placement),trees=tree_count,rocks=stone_count,tufts=total,
            sha256={p.relative_to(ROOT).as_posix():sha(p) for p in links},cells=cells)
(CONF/'landscape_017.json').write_text(json.dumps(report,separators=(',',':'))+'\n',newline='\r\n')
print('PASS landscape')
