"""Validate stored derivatives without regenerating any scene, geography or source material."""
import sys, gzip, zlib, math
from scipy.spatial import cKDTree
from import_forest_017a import ROOT, OUT, RAW, DOC, CONF, LOCK, COPY, load, save, digest, collections, json, check_previous_project, np
from nomade_ground import terrain, sample, shore, reserved

if not __debug__:
    raise SystemExit("Run without Python -O")
baseline=load(DOC/'baseline.json')
for name,expected in baseline['sha256'].items():
    path=ROOT/name
    if name=='project.godot':check_previous_project(expected)
    else:assert digest(path)==expected,name
print("Protected files",collections.Counter(k.split('/')[0] for k in baseline['sha256']))
src=load(LOCK)
inventory=load(DOC/'inventory.json')
bundle=load(CONF/'forest_017a.json')
manifest=load(CONF/'manifest_017a.json')
V=manifest['variants']
approved=bundle['approved']
assert src['inherits']==digest(CONF.parent/'reborn/allowed_assets_017.json')
assert manifest['policy']==digest(LOCK) and len(src['files'])==len(inventory)==25
assert len(src['sources'])==13 and len(approved)==65 and len(V)==69
assert set(approved)==set(load(CONF/'gallery.json'))==set(V)-set(load(DOC/'distribution.json')['excluded'])
for key,value in bundle['hashes'].items():assert digest(ROOT/key.removeprefix('res://'))==value,key
assert load(CONF/'portraits.json')['_manifest']==digest(CONF/'manifest_017a.json')
raw=0
for key,sha in src['files'].items():
    assert inventory[key]['sha256']==sha
    if (RAW/key).exists():
        assert digest(RAW/key)==sha,key
        raw+=1
    if key.endswith('.glb'):
        item=inventory[key]['source']
        assert item['license'].startswith('CC-BY-4.0 ') and item['author'] and item['source'].startswith('https://sketchfab.com/')
if '--require-raw' in sys.argv:assert raw==25
assert inventory[COPY]['member_sha256']==inventory[src['duplicates'][COPY]]['member_sha256']
assert len(inventory[COPY]['member_sha256'])==44
print("Local originals",raw,"/ 25, matching duplicate members 44")
credits=load(DOC/'attributions.json')
assert set(credits)==set(inventory)
for name,row in credits.items():
    assert row['license'] in ('CC0-1.0','CC-BY-4.0') and row['author'] and row['source'] and row['sha256']==src['files'][name]
    assert row['sha256'] in (DOC.parent/'THIRD_PARTY_ASSETS.md').read_text(encoding='utf8')
for path,sha in manifest['maps'].items():
    assert digest(OUT/path)==sha,path
for path in [*manifest['maps'],'portraits_leaf.png']:
    opt=(OUT/(path+'.import')).read_text()
    assert 'compress/mode=2' in opt and 'mipmaps/generate=true' in opt,path
stats={}
for key,entry in V.items():
    assert entry['origin'] in src['sources'] and entry['height']>0 and entry['diam']>0
    path=OUT/(key+'.bin')
    assert digest(path)==entry['sha256']
    buf=path.read_bytes()
    ends=0
    bounds=[]
    costs=[]
    for parts in entry['lods']:
        verts=[]
        costs.append(sum(row[2] for row in parts))
        for m,ofs,n in parts:
            assert n>0 and ends==ofs and m in manifest['materials']
            ends+=96*n
            data=np.frombuffer(buf,'<f4',24*n,ofs)
            assert np.isfinite(data).all(),key
            norm=np.linalg.norm(data[n*9:n*18].reshape(-1,3),axis=1)
            assert (norm>.95).mean()>.99 and norm.max()<1.02,(key,norm.min(),norm.max())
            verts.append(data[:n*9].reshape(-1,3))
        if len(bounds)==0 and 'sockets' in entry:
            delta=cKDTree(verts[0]).query(entry['sockets'])[0]
            assert delta.max()<.0001,(key,delta.max())
        p=np.vstack(verts)
        bounds.append([p.min(0),p.max(0)])
    b=np.asarray(bounds)
    assert len(bounds)==3 and len(buf)==ends and np.allclose(b[0],entry['bounds'],atol=.001),key
    drift=float(np.max(np.linalg.norm(b.mean(1)-b[0].mean(0),axis=1))/np.max(np.ptp(b[0],axis=0)))
    assert drift<.27,(key,drift)
    stats[key]=dict(triangles=costs+[2],center_shift_relative=round(drift,4),approved=key in approved)
print("Mesh files",len(stats),"maps",len(manifest['maps']),"worst normalized center shift",max(q['center_shift_relative'] for q in stats.values()))
instances=load(OUT/'instances.json')
details=load(OUT/'details.json')
old=load(OUT.parent/'reborn/objects.json')[:baseline['unique']]
ids={r[8]:r for r in instances}
assert len(ids)==len(instances)==bundle['instances'] and set(q[0] for q in instances)==set(approved)
trees=[r for r in instances if r[-1]=='tree']
counts=collections.Counter(r[0] for r in trees)
dist=load(DOC/'distribution.json')
assert counts==dist['trees'] and len(trees)+len(old)==dist['total'] and 1<=len(trees)/len(old)<=2
assert collections.Counter(r[0] for r in details)==dist['details']
assert len([r for r in trees if r[6]>=50])==3
for key,x,y,z,a,k,h,d,uid,kind in instances:
    assert abs(V[key]['height']*k-h)<.001 and abs(V[key]['diam']*k-d)<.001 and kind==V[key]['kind'],uid
a=np.array([[q[2],q[4],np.clip(q[7]*(.019 if q[7]>=10 else .017),.064,.57)] for q in old]+[[q[1],q[3],q[7]*.5] for q in trees])
i,j=cKDTree(a[:,:2]).query_pairs(2*a[:,2].max()+1,output_type='ndarray').T
gap=np.linalg.norm(a[i,:2]-a[j,:2],axis=1)-a[i,2]-a[j,2]
assert gap.min()>=0,(i[gap.argmin()],j[gap.argmin()],gap.min())
xyz=np.asarray([q[1:4] for q in instances+details]+[q[2:5] for q in old])
x,y,z=xyz.T
shore_min=float(sample(shore,x,z).min())
marker_min=float(sample(reserved,x,z).min())
assert shore_min>0 and marker_min>0 and y.min()>0
assert np.max(np.abs(y-terrain(x,z)[0]))<.016
print("Tree models",len(counts),"trees",len(a),"min gap",round(gap.min(),3),"shore",shore_min,"reservations",marker_min)
fruit=load(OUT/'fruit.json')
assert len(set(q[0] for q in fruit))==len(fruit)==sum(len(V[row[0]].get('sockets',[])) for row in instances)
for fid,key,px,py,pz,n in fruit:
    base,idx=fid.split('-')
    name,x,y,z,a,k,h,d,uid,kind=ids[base]
    assert key==name and int(idx)==n
    u,b,v=np.asarray(V[key]['sockets'][n])*k
    target=[x+math.cos(a)*u+math.sin(a)*v,y-min(.28,h*.018)+b,z+math.cos(a)*v-math.sin(a)*u]
    assert np.linalg.norm(np.subtract(target,[px,py,pz]))<.001,fid
print("Fruit anchors",collections.Counter(q[1] for q in fruit),"understory",len(details))
shapes=collections.defaultdict(list)
for _,_,block in load(OUT/'collisions.json'):
    for row in block:
        assert row[6]>0 and np.linalg.norm(np.subtract(row[:3],row[3:6]))>0
        shapes[row[-1]].append(row)
assert set(shapes)=={row[8] for row in instances if row[-1]!='shrub'}
for row in trees:
    s=shapes[row[8]]
    assert s[0][1]<=row[2] and s[0][4]>row[2] and s[0][6]>=row[7]*.46
    assert max(p[4] for p in s)>row[2]+min(1.75,row[6]*.2)
roots=load(DOC/'roots.json')
data=(OUT/'roots.bin').read_bytes()
blocks=load(OUT/'regions.json')
assert len(blocks)==roots['regions'] and sum(len(b[4]) for b in blocks)==roots['colliders']
for reg in blocks:
    start,size,n=reg[-1]
    full=zlib.decompress(data[start:start+size])
    assert len(full)==n==sum(q[2]*96 for q in reg[3]) and np.isfinite(np.frombuffer(full,'<f4')).all()
paths=json.loads(gzip.decompress((DOC/'rootpaths.json.gz').read_bytes()))
parents={}
assert len(paths)==roots['paths'] and len(set(q[0] for q in paths))==roots['stems']
for uid,j,sub,points in paths:
    p=np.asarray(points)
    if sub:
        assert np.min(np.linalg.norm(parents[uid,j]-p[0,:3],axis=1))<.0001
    else:
        parents[uid,j]=p[:,:3]
        if uid.startswith('base_'):
            row=old[int(uid[5:])]
            center=row[2:5:2]
            radius=min(.57,row[7]*.019)
        else:
            row=ids[uid]
            center=row[1:4:2]
            radius=row[7]*.5
        assert np.linalg.norm(p[0,[0,2]]-center)<radius
    x,y,z,r,g,s=p.T
    assert np.all(r>0) and (y-r-s)[int(sub>0):].max()<.0001 and y[-1]+r[-1]<g[-1],uid
x,y,z,r,g,s=np.vstack([q[3] for q in paths]).T
assert np.max(abs(terrain(x,z)[0]-g))<.001 and sample(shore,x,z).min()>0 and sample(reserved,x,z).min()>0
print("Roots",len(paths),"contact samples",len(x),"forks",len(paths)-len(parents),"rock support samples",int((s>g).sum()))
save(DOC/'verification.json',dict(geometry=stats,tree_count=len(trees)+len(old),new_tree_variants=len(counts),gap=float(gap.min()),shore_min=shore_min,marker_min=marker_min,root_samples=len(x),fruit=len(fruit),raw=raw))
print("PASS offline 01.7A")
