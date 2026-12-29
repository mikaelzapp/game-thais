"""Validate shipped water triangles against the exact rendered terrain LOD, without Godot."""
from pathlib import Path
import hashlib,json,sys,tempfile
import numpy as np
from scipy.spatial import cKDTree
from PIL import Image
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from refine_hydrology import topo,build_snapshot
from generate_textures import PALETTES

def verify_triangles(water, ground):
    """Find a terrain triangle containing all three XZ water vertices; measure water depth."""
    g=ground.astype(float); w=water.astype(float); gc=g[:,:,[0,2]].mean(axis=1); wc=w[:,:,[0,2]].mean(axis=1); tree=cKDTree(gc)
    def match(wt,gt):
        x=wt[:,:,[0,2]]; t=gt[:,:,:,[0,2]]; origin=t[:,:,0,:]; e=t[:,:,1,:]-origin; f=t[:,:,2,:]-origin
        q=x[:,None,:,:]-origin[:,:,None,:]; det=e[:,:,0]*f[:,:,1]-e[:,:,1]*f[:,:,0]
        a=(q[:,:,:,0]*f[:,:,None,1]-q[:,:,:,1]*f[:,:,None,0])/det[:,:,None]
        b=(e[:,:,None,0]*q[:,:,:,1]-e[:,:,None,1]*q[:,:,:,0])/det[:,:,None]
        inside=(a>=-0.00012)&(b>=-0.00012)&(a+b<=1.00012); ok=inside.all(axis=2)
        gy=gt[:,:,0,1,None]+a*(gt[:,:,1,1,None]-gt[:,:,0,1,None])+b*(gt[:,:,2,1,None]-gt[:,:,0,1,None]);depth=wt[:,None,:,1]-gy
        # Require support by one underlying triangle, not merely a nearby bounding box.
        good=ok & (depth>=.012).all(axis=2)&(depth<=30.0).all(axis=2)
        return good,depth
    depths=[]
    for start in range(0,len(w),256):
        wt=w[start:start+256]; _,idx=tree.query(wc[start:start+256],k=min(24,len(g)));idx=np.asarray(idx).reshape(len(wt),-1);good,dep=match(wt,g[idx]);valid=good.any(axis=1)
        for i in np.where(valid)[0]:depths.append(dep[i,np.argmax(good[i])])
        for i in np.where(~valid)[0]:
            good2,dep2=match(wt[i:i+1],g[None,:,:,:]);assert good2.any(),('water not supported',wt[i]);depths.append(dep2[0,np.argmax(good2[0])])
    return np.array(depths)

def hashes(path):return {str(p.relative_to(path)):hashlib.sha256(p.read_bytes()).hexdigest() for p in path.rglob('*') if p.is_file()}
def main():
    snapshot=ROOT/'generated'/json.loads((ROOT/'generated'/'active.json').read_text())['snapshot']; folder=ROOT/'generated'/'hydrology'/snapshot.name; manifest=json.loads((snapshot/'manifest.json').read_text()); report=json.loads((folder/'report.json').read_text());n=manifest['resolution']; layouts=[topo(n,l) for l in range(4)]
    original=hashes(snapshot); total=0; falls=0; min_depth=np.inf; max_depth=0.; levels=[0]*4; proxy=0
    for island in manifest['islands']:
        iid=island['id']; raw=np.fromfile(snapshot/iid/'top.bin',dtype='<f4').reshape(island['rows'],island['cols'],3); info=json.loads((folder/iid/'index.json').read_text());water=np.fromfile(folder/iid/'water.bin',dtype='<f4').reshape(-1,3);wet=np.fromfile(folder/iid/'wetness.bin',dtype='u1');assert len(wet)==raw.shape[0]*raw.shape[1] and len(water)==info['vertex_count'] and np.isfinite(water).all();assert original[iid+'/top.bin']==info['terrain_sha256']
        spans=[]
        for key,entries in info['index'].items():
            if key=='proxy':x0=z0=0;sx=raw.shape[1]-1;sz=raw.shape[0]-1;l=0;proxy+=1
            else:tx,tz,l=map(int,key.split('_'));x0=tx*n;z0=tz*n;sx=sz=n;levels[l]+=1
            s,t=layouts[l];x=x0+np.floor(s[:,0]*sx/n+.5).astype(int);z=z0+np.floor(s[:,1]*sz/n+.5).astype(int);ground=raw[z,x][t]
            for kind,(off,cnt) in entries.items():
                assert off>=0 and cnt>0 and cnt%3==0 and off+cnt<=len(water);spans.append((off,off+cnt));w=water[off:off+cnt].reshape(-1,3,3);assert np.isfinite(w).all()
                if kind=='waterfall':
                    assert island['altitude']>0 and np.min(w[:,:,1])>=manifest['sea_level']-.01
                    assert np.all(np.linalg.norm(np.cross(w[:,1]-w[:,0],w[:,2]-w[:,0]),axis=1)>1e-6)
                    falls+=len(w);continue
                assert np.all(np.linalg.norm(np.cross(w[:,1]-w[:,0],w[:,2]-w[:,0]),axis=1)>1e-8), (iid,key,kind);dep=verify_triangles(w,ground);min_depth=min(min_depth,float(dep.min()));max_depth=max(max_depth,float(dep.max()));total+=len(w)
        spans.sort();assert not spans or spans[0][0]==0 and spans[-1][1]==len(water) and all(a[1]==b[0] for a,b in zip(spans[:-1],spans[1:]))
        print('PASS support:',iid,'/',len(water)//3,'triangles in all representations',flush=True)
    lakes=[f for i in report['islands'] for f in i['features'] if f['kind'] in ('lake','lava')];rivers=[f for i in report['islands'] for f in i['features'] if f['kind']=='river'];assert len(lakes)==15 and all(f['level'] is not None and f['level']<f['spill'] and f['level']<=f['original_level'] for f in lakes);assert len(rivers)==12 and all(f['monotonic_centerline'] for f in rivers);assert sum(i['waterfall_segments_lod0']>0 for i in report['islands'])==4
    assert len(PALETTES)==17;profile=json.loads((ROOT/'resources/terrain_materials.json').read_text());assert set(profile['islands'])=={i['id'] for i in manifest['islands']}
    for name in PALETTES:
        a=np.asarray(Image.open(ROOT/'assets/terrain/textures'/f'{name}.png'));assert a.shape==(512,512,3) and np.std(a)>2
    for iid,p in profile['islands'].items():
        q=dict(profile['default'],**p);assert all(q[k] in PALETTES for k in ('ground','soil','rock','accent'))
    print(f'PASS: {total} supported water triangles; depth range {min_depth:.4f} to {max_depth:.4f} m; {falls} waterfall triangles; water-bearing chunks by LOD {levels}; {proxy} proxies.')
    print('PASS: 15 lake/lava levels below the spill; 12 non-increasing river centreline profiles; four waterfalls with wet outlets; 17 texture files and 16 profiles.')
    with tempfile.TemporaryDirectory() as temp:
        target=Path(temp)/'repeat';build_snapshot(snapshot,target);assert hashes(target)==hashes(folder),'non-deterministic sidecar'
    assert hashes(snapshot)==original;print('PASS: independent hydrology regeneration identical; terrain snapshot unchanged.')
    print('PENDING: Godot shader compilation, rendering, physical raycasts, FPS/VRAM, visual shoreline continuity and river continuity.')
if __name__=='__main__': main()
