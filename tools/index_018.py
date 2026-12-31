"""Map existing root triangles and collision segments to their tree, without re-baking."""
from import_forest_017a import OUT, ROOT, DOC, load, save, json, np, collections
import gzip,zlib
regions=load(OUT/'regions.json')
paths=json.loads(gzip.decompress((DOC/'rootpaths.json.gz').read_bytes()))
groups=collections.defaultdict(list)
for uid,j,sub,points in paths:groups[uid].append((sub,np.asarray(points)))
old=load(OUT.parent/'reborn/objects.json')
stems=[(x,z,h,'base_'+str(i))for i,(_,_,x,_,z,_,_,h) in enumerate(old[:1271])if h>12]
stems+=[(x,z,h,uid)for _,x,_,z,_,_,h,_,uid,kind in load(OUT/'instances.json') if kind=='tree' and h>=11]
ranges={}
payload=(OUT/'roots.bin').read_bytes()
for i,(cx,_,cz,parts,segments,span) in enumerate(regions):
    if parts[0][0]!='wood':continue
    raw=zlib.decompress(payload[span[0]:span[0]+span[1]])
    n=parts[0][2]*3
    uv=np.frombuffer(raw,'<f4',2*n,n*24).reshape(-1,2)
    s=0
    for x,z,h,uid in stems:
        if x//32*32+16!=cx or z//32*32+16!=cz:continue
        if uid in groups:
            begin=s
            for sub,p in groups[uid]:
                sides=5 if sub else 10 if h>=39 else 7 if h>=25 else 5
                s+=(len(p)-1)*6*sides
            key='b'+uid[5:] if uid.startswith('base_') else 'f'+uid
            ranges[key]=[i,begin,s-begin,[]]
            for sub,p in groups[uid]:
                for point in p[:-1]:
                    j=sum(len(row[3])for row in ranges.values() if row[0]==i)
                    if j<len(segments) and np.allclose(point[:3],segments[j][:3],atol=.000016,rtol=0):ranges[key][3].append(j)
        if s+120<=n and abs(uv[s+2,0]-.25)<1e-5:s+=120
    assert n==s,(i,n,s)
    assert sum(len(r[3]) for r in ranges.values() if r[0]==i)==len(segments)
assert len(ranges)==854
save(ROOT/'resources/nomade/graphics/root_owners.json',ranges)
print('Roots',len(ranges),'segments',sum(len(v[3])for v in ranges.values()))
