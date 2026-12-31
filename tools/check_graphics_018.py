"""Independent data checks, never starts Godot or writes authoring state."""
from pathlib import Path
import json,hashlib,zlib
import numpy as np
from nomade_ground import yy,reserved,shore,terrain

ROOT=Path(__file__).resolve().parents[1]
D=ROOT/'assets/nomade'
CFG=ROOT/'resources/nomade'
def read(path):
    return json.loads(path.read_text(encoding='utf-8'))
def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f,'sha256').hexdigest()
def verify():
    if not __debug__:raise SystemExit('Use Python without -O')
    ref=read(ROOT/'docs/01_8/baseline.json')
    for path,h in ref['protected'].items():
        assert digest(ROOT/path)==h,path
    print('Protected files SHA-256',len(ref['protected']))
    for f,h in read(CFG/'graphics/fields.json').items():
        assert digest(D/'graphics'/f)==h,f
    print('Masks and seed tables verified')
    area=np.fromfile(D/'graphics/land.bin',np.uint8).reshape(500,600,4)
    block=(shore<1.35)|(reserved<1.2)|(yy<1.1)
    assert np.array_equal(area[:,:,3]>0,block)
    # Decode the exact per-instance transform layout used by MultiMesh.
    payload=(D/'reborn/meadow.bin').read_bytes()
    info=read(CFG/'reborn/landscape_017.json')
    total=masked=wet=0
    for _,_,_,start,n,count in info['cells']:
        a=np.frombuffer(zlib.decompress(payload[start:start+n]),'<f4').reshape(count,16)
        assert np.isfinite(a).all()
        x,z=a[:,3],a[:,11]
        r,c=(z+250).astype(int),(x+300).astype(int)
        assert (np.abs(z)<250).all() and (np.abs(x)<300).all()
        skip=area[r,c,3]>0
        wet+=int(np.sum((shore[r,c]==0)&~skip))
        masked+=int(np.sum(skip))
        total+=count
    assert wet==0 and total==info['tufts']
    print('Tuft anchors',total,'in exclusion pixels',masked,'freshwater pixels outside mask',wet)
    litter=read(D/'graphics/litter.json')
    v=np.asarray([i[2:5] for i in litter])
    assert not np.any(block[(v[:,2]+250).astype(int),(v[:,0]+300).astype(int)])
    err=np.max(abs(v[:,1]-terrain(v[:,0],v[:,2])[0]))
    assert err<.001
    print('Litter',len(v),'max terrain error m',round(float(err),6))
    ownership=read(CFG/'graphics/root_owners.json')
    regions=read(D/'forest/regions.json')
    originals=read(D/'graphics/sources.json')
    ids=set()
    for k,(i,first,n,indices) in ownership.items():
        region=regions[i]
        assert k in originals and region[3][0][0]=='wood'
        assert n>0 and first>=0 and first+n<=3*region[3][0][2]
        for j in indices:
            assert (i,j) not in ids and 0<=j<len(region[4])
            ids.add((i,j))
    assert len(ids)==sum(len(r[4]) for r in regions)==6274
    assert len(ownership)==854
    print('Verified',len(ownership),'root owners and',len(ids),'segments')
    print('OFFLINE OK')
if __name__=='__main__':verify()
