"""Find the exact visual and physical root ranges of one real representative per variant."""
from import_forest_017a import *
from nomade_ground import terrain
import zlib
data=load(OUT/'instances.json')
regions=load(OUT/'regions.json')
stems=load(CACHE/'stems.json')
paths=collections.defaultdict(list)
for uid,j,sub,points in load(CACHE/'rootpaths.json'):paths[uid].append((sub,np.array(points)))
offsets=collections.defaultdict(int)
collisions=collections.defaultdict(int)
by_uid={}
for x,z,h,d,uid,model in stems:
    region=next((i for i,s in enumerate(regions) if s[0]==x//32*32+16 and s[2]==z//32*32+16),None)
    if not paths[uid]:continue
    assert region is not None
    start=offsets[region];phys=collisions[region]
    for sub,p in paths[uid]:
        sides=5 if sub else 10 if h>=39 else 7 if h>=25 else 5
        offsets[region]+=(len(p)-1)*sides*6
        collisions[region]+=int((np.minimum(p[:-1,3],p[1:,3])>=.132).sum())
    seq=regions[region]
    raw=(OUT/'roots.bin')
    by_uid[uid]=[region,start,offsets[region]-start,phys,collisions[region]-phys]
    # Twigs between trees are separate from the structural roots.
    with raw.open('rb') as f:
        f.seek(seq[5][0]);buf=zlib.decompress(f.read(seq[5][1]))
    v=np.frombuffer(buf,'<f4',seq[3][0][2]*9).reshape(-1,3)
    end=offsets[region]
    if end<len(v):
        # Each fallen twig starts with a radius of .032 and a ~.19 m first segment.
        if end+120<=len(v):
            u=np.frombuffer(buf,'<f4',len(v)*2,len(v)*24).reshape(-1,2)
            if abs(u[end+2,0]-.25)<1e-4:offsets[region]+=120
for i,seq in enumerate(regions):
    if seq[3][0][0]!="wood":continue
    assert offsets[i]==seq[3][0][2]*3,(i,offsets[i],seq[3][0])
    assert abs(collisions[i]-len(seq[4]))<=1
table={}
for name in load(CONF/'forest_017a.json')['approved']:
    choices=[q for q in data if q[0]==name]
    row=max(choices,key=lambda q:q[6])
    _,x,y,z,_,_,_,_,uid,_=row
    row_data=dict(row=row,roots=by_uid.get(uid,[]),support=[],extent=[0,0,0])
    if uid in by_uid:
        p=np.vstack([q for _,q in paths[uid]])
        row_data['extent']=np.ptp(p[:,:3],axis=0).round(3).tolist()
    radius=max(2.2,max(row_data['extent'])*.68)
    t=np.linspace(-radius,radius,15)
    a,b=np.meshgrid(t,t)
    row_data['support']=[radius,(terrain(x+a,z+b)[0]-y).round(4).tolist()]
    table[name]=row_data
save(CONF/'gallery.json',table)
print('PASS isolated gallery',len(table))