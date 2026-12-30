"""Additive forest layer, preserving all 01.7 objects and water. Distances are in metres."""
from import_forest_017a import *
from nomade_ground import xx,zz,yy,sx,sz,terrain,shore,reserved,island,base,sample,smooth
from scipy.spatial import cKDTree,ConvexHull
from scipy.ndimage import gaussian_filter
import math
R=np.random.default_rng(12001701)
V=load(CONF/'manifest_017a.json')['variants']
old=load(OUT.parent/'reborn/objects.json')
excluded={'mighty_1':'low secondary stem offset','grove_60':'autumn variant','grove_63':'autumn variant','grove_85':'ambiguous height and near-identical shrub'}
def ground(x,z):return float(terrain(np.asarray(x),np.asarray(z))[0])
def v2(x,z):return np.array([x,z])
def rounded(row):return [round(float(q),5) if isinstance(q,(float,np.floating)) else q for q in row]
def zone(field,x,z):return field[int(z+250),int(x+300)]
def noise(n):
    f=gaussian_filter(R.normal(size=xx.shape),n)
    return f/f.std()
def candidates(mask,n):
    w=mask.ravel()
    ids=R.choice(len(w),n,p=w/w.sum())
    return np.stack([xx.ravel()[ids],zz.ravel()[ids]],axis=1)+R.uniform(-.47,.47,(n,2))
# Protect marker corridors and the inspection cameras, including the short flight path.
paths=np.full(xx.shape,1000.)
for a,b in [((31,156),(5,112)),((5,112),(-62,23)),((-62,23),(-125,-39)),((31,156),(81,133))]:
    ab=np.subtract(b,a)
    t=np.clip(((xx-a[0])*ab[0]+(zz-a[1])*ab[1])/np.dot(ab,ab),0,1)
    paths=np.minimum(paths,np.hypot(xx-a[0]-t*ab[0],zz-a[1]-t*ab[1]))
for a in load(ROOT/'resources/nomade/inspection_points.json'):
    x,y,z=a['camera_local']
    paths=np.minimum(paths,np.hypot(xx-x,zz-z))
stand=smooth(-.84,1.3,noise(20)+.55*noise(7)+.15*noise(2))
light=smooth(-1,1,noise(12))
dry=(shore>2.4)&(reserved>2.1)&(yy>2.25)&(paths>2.5)&(sx*sx+sz*sz<.32)
mass=dry*smooth(2,9,yy)*(.042+.958*stand**1.5)
occupied=collections.defaultdict(list)
roots=[]
trees=[]
extras=[]
fruit=[]
marks={}
rocks=old[1271:3114]
rock_kd=cKDTree([q[2:5:2] for q in rocks])
def add_spot(x,z,r,c):
    occupied[int(x//10),int(z//10)].append((x,z,r,c))
def free(x,z,r,c):
    if not zone(dry,x,z) or zone(reserved,x,z)<r+1.8 or zone(shore,x,z)<r+1.8:return False
    for i in range(int(x//10)-3,int(x//10)+4):
        for j in range(int(z//10)-3,int(z//10)+4):
            for a,b,d,w in occupied.get((i,j),()):
                if (a-x)**2+(b-z)**2<max(d+r+.29,min(w,c)*1.17+.17*max(w,c))**2:return False
    for i in rock_kd.query_ball_point([x,z],r+5):
        q=rocks[i]
        if (q[2]-x)**2+(q[4]-z)**2<(r+q[-1]*.82+.21)**2:return False
    return True
for i,(aid,_,x,y,z,yaw,scale,h) in enumerate(old[:1271]):
    r=np.clip(h*(.019 if h>=10 else .017),.064,.57)
    add_spot(x,z,r,h*.148)
    if h>12:roots.append((x,z,h,r*2,'base_'+str(i),aid))
def plant(name,x,z,h,yaw=None,marker=None):
    data=V[name]
    scale=h/data['height']
    y=ground(x,z)
    d=data['diam']*scale
    c=max(np.subtract(*data['bounds'][::-1])[[0,2]])*scale*.45
    if not free(x,z,d*.5,c):return False
    if yaw is None:yaw=R.uniform(0,np.pi*2)
    uid=marker or 'F%05d'%len(trees)
    row=rounded([name,x,y,z,yaw,scale,h,d,uid,data['kind']])
    trees.append(row)
    add_spot(x,z,d*.5,c)
    if h>=11 and data['kind']=='tree':roots.append((x,z,h,d,uid,name))
    if marker:marks[marker]=row
    if 'sockets' in data:
        for idx,p in enumerate(data['sockets']):
            a,b,t=np.array(p)*scale
            px=x+a*math.cos(yaw)+t*math.sin(yaw)
            pz=z+t*math.cos(yaw)-a*math.sin(yaw)
            py=y-min(.28,h*.018)+b
            fruit.append(rounded([uid+'-'+str(idx),name,px,py,pz,idx]))
    return True
# Deliberate landmarks on separate slopes and sheltered pockets.
for args in [('ancient',-86.5,-73.5,56.,.24,'ancestral'),('cave',178.5,-33.5,52.,-.16,'fenda'),('mighty_2',-185.5,-104.5,50.5,.48,'vigia'),('oakscan',-147.5,105.5,44.,.31,'oco'),('big',-100.5,-137.5,34.,.71,'torcido')]:
    if not plant(*args):raise ValueError(args)
# Fruit grove, clustered birch stand, old oaks near the water.
for name,tag,x0,z0,n,lo,hi in [('grove_3','pomar',57,30,6,6,9),('grove_9','cereja',65,30,5,6,9),('grove_12','ameixa',48,35,4,5,8),('birch_1','betula',122,52,25,10,17),('oak_03','lago',91,-69,6,21,30)]:
    count=0
    for _ in range(900):
        x,z=R.normal([x0,z0],4 if count==0 else 12)
        if plant(name if tag!='betula' else 'birch_'+str(1+count%5),x,z,R.uniform(lo,hi),marker=tag if not count else None):count+=1
        if count>=n:break
    assert count
tiers=[
 (['oak_05','oak_06','oak_07','oak_08','mighty_3'],122,25,36),
 (['oak_01','oak_02','oak_03','oak_04','grove_54','grove_57','grove_72','grove_66','grove_69','grove_45','grove_51','grove_6','grove_35','grove_78','grove_80'],295,12,23.9),
 (['oak_09','oak_10','oak_11','fir_1','fir_2','fir_3','grove_37','grove_48','birch_2','birch_3','birch_4','birch_5','grove_3','grove_9','grove_12'],364,5,11.8),
 (['island_tree_03','island_tree_01','tree_small_02','grove_39','grove_88','grove_91','oak_15','oak_16','oak_17','fir_4','fir_5','fir_6'],410,2.2,4.96),
 (['oak_12','oak_13','oak_14','fir_7','fir_8','fir_9'],285,.82,1.92),
 (['grove_18','grove_15','grove_42','grove_75'],315,.85,2.25),
 (['grove_33','grove_83'],62,.34,.62)]
for pool,n,lo,hi in tiers:
    count=0
    for x,z in candidates(mass,n*90):
        name=pool[count%len(pool)] if count<len(pool) else str(R.choice(pool))
        if name.startswith('island') and yy[int(z+250),int(x+300)]>14 and count>=len(pool):continue
        if name in ('grove_35','grove_78','grove_80','grove_37') and count>=len(pool) and R.random()<.7:continue
        if h0:=V[name]['height']:
            h=R.uniform(lo,hi)
            if V[name]['kind']=='tree':h=np.clip(h,h0*.51,h0*1.69)
        if name=='mighty_3' and count>10 and R.random()<.6:continue
        if V[name]['kind']=='log':
            i,j=int(z+250),int(x+300)
            yaw=math.atan2(sx[i,j],sz[i,j])
            if max(abs(ground(x+q*math.cos(yaw),z-q*math.sin(yaw))-ground(x,z)) for q in [-2.,2.])>.17:continue
        else:yaw=None
        if plant(name,x,z,h,yaw):count+=1
        if count>=n:break
    print(pool[0],count,'/',n,flush=True)
assert set(V)-set(excluded)==set(row[0] for row in trees)
# Keep the roots of landmark trees visible, and leave sightlines on two bends of the shore.
# Only filter the additions. Do not touch the 01.7 geometry or its vegetation.
def sightline(q):
    name,x,y,z,yaw,k,h,d,uid,role=q
    if uid in marks:return True
    for a,b,r in [(-86.5,-73.5,19.),(178.5,-33.5,13.),(-147.5,105.5,13.),(-100.5,-137.5,9.),(61.,37.,7.),(66.,-84.,12.),(-116.,8.,7.)]:
        if math.hypot(a-x,b-z)<r+min(h*.18,3.7) and h>1.15:return False
    return True
trees[:]=[q for q in trees if sightline(q)]
ids=set(q[8] for q in trees)
fruit[:]=[q for q in fruit if q[0].split('-')[0] in ids]
roots[:]=[q for q in roots if q[4] in ids or q[4].startswith('base_')]
positions=[[*q[2:5:2]] for q in old[:1271]]+[q[1:4:2] for q in trees]
radii=np.array([np.clip(q[7]*(.019 if q[7]>=10 else .017),.064,.57) for q in old[:1271]]+[q[7]*.5 for q in trees])
trunks=cKDTree(positions)
def under(name,x,z,h):
    if abs(x)>298 or abs(z)>248 or zone(reserved,x,z)<1.0 or zone(shore,x,z)<1.75 or zone(paths,x,z)<1. or zone(yy,x,z)<1.7:return False
    dist,idx=trunks.query((x,z))
    if dist<radii[idx]+.16:return False
    dist,idx=rock_kd.query((x,z))
    if dist<rocks[idx][-1]*.62:return False
    scale=h/base[name]['lods'][0]['height_m']
    extras.append(rounded([name,x,ground(x,z),z,R.uniform(0,6.283),scale,h]))
    return True
# Grouped flowers near shore, in gaps and around root buttresses.
flowers=['flower_empodium','flower_heliophila','dandelion_01']
for i,(x,z) in enumerate(candidates(dry*(.12+light*(1.-stand)+np.exp(-shore*.15)*4),112)):
    if i==0:x,z=-73.,-69.
    if i in (1,2,3,4):x,z=-73.+(i-2)*.85,-69.
    for j in range(57):
        bx,bz=R.normal([x,z],2.12)
        under(flowers[i%3 if R.random()<.83 else R.integers(3)],bx,bz,R.uniform(.34,.61) if i<5 else R.uniform(.19,.49))
for i,(x,z,h,d,uid,name) in enumerate(roots):
    for j in range(72 if h>=39 else (11 if h>=25 else 3)):
        theta=R.uniform(0,6.283)
        dist=d*.52+R.uniform(.15,1.38+d*.98)
        kind=str(R.choice(['fern_02','fern_02','moss_01','shrub_01',flowers[i%3],'pine_roots']))
        if h>=39 and j%2==0:kind=flowers[j%3]
        under(kind,x+math.cos(theta)*dist,z+math.sin(theta)*dist,base[kind]['lods'][0]['height_m']*R.uniform(.85,1.9))
for x,z in candidates(mass,134):under('tree_stump_01',x,z,R.uniform(.32,.88))
save(OUT/'instances.json',trees)
save(OUT/'details.json',extras)
save(OUT/'fruit.json',fruit)
save(CACHE/'stems.json',roots)
save(CACHE/'landmarks.json',marks)
pop=[q for q in trees if q[9]=='tree']
assert len(pop)>=1271
print('PASS forest trees',len(pop)+1271,'additions',len(pop),'understory',len(extras),'fruit',len(fruit),'roots',len(roots))
print('marks',[(k,t[1:4]) for k,t in marks.items()])
save(DOC/'distribution.json',dict(before=1271,total=len(pop)+1271,trees=dict(collections.Counter(q[0] for q in pop)),details=dict(collections.Counter(q[0] for q in extras)),excluded=excluded,landmarks=marks))
