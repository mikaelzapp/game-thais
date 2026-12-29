"""Compact LOD0 triangle-patch index, not a world-sized list of grass instances.
The terrain and existing hydrology are read-only. Runtime positions are sampled
inside these exact triangles. No triangles with wet vertices are accepted.
"""
from pathlib import Path
import argparse,hashlib,json,math,shutil,tempfile
import numpy as np
from scipy.ndimage import binary_dilation
from refine_hydrology import topo
ROOT=Path(__file__).resolve().parents[1]
CFG=ROOT/'resources/micrograss.json'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def snapshot():return ROOT/'generated'/json.loads((ROOT/'generated/active.json').read_text())['snapshot']
def build(src,dest,verbose=True):
    cfg=json.loads(CFG.read_text());m=json.loads((src/'manifest.json').read_text()); n=m['resolution']; cells=cfg['patch_cells']; assert n%cells==0
    s,t=topo(n,0); logical=s[t]; groups=np.floor(logical.mean(axis=1)/cells).astype(int); w=n//cells
    group_ids=groups[:,1]*w+groups[:,0]; all_groups=[np.flatnonzero(group_ids==i) for i in range(w*w)]
    assert len(t)==2*n*n and len(np.unique(np.concatenate(all_groups)))==len(t)
    dest=Path(dest);dest.mkdir(parents=True,exist_ok=True); report=[]
    for d in m['islands']:
        iid=d['id']; p=cfg['islands'][iid]; alt=d['altitude']; base=alt if alt>0 else m['sea_level']; path=src/iid; hp=ROOT/'generated/hydrology'/src.name/iid
        assert json.loads((hp/'index.json').read_text())['terrain_sha256']==sha(path/'top.bin')
        raw=np.fromfile(path/'top.bin',dtype='<f4').reshape(d['rows'],d['cols'],3); wet=np.fromfile(path/'wet.bin',dtype='u1').reshape(raw.shape[:2]); moisture=np.fromfile(hp/'wetness.bin',dtype='u1').reshape(raw.shape[:2]); blocked=binary_dilation((wet>0)|(moisture==255),iterations=1)
        index={}; chunks=[]; off=0; area_total=0.; patches=0
        if p['density']>0:
            for tz in range(d['nz']):
                for tx in range(d['nx']):
                    gx=logical[:,:,0]+tx*n;gz=logical[:,:,1]+tz*n;v=raw[gz,gx].astype(float); cross=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]); area=abs(cross[:,1])*.5; slope=np.abs(cross[:,1])/np.maximum(np.linalg.norm(cross,axis=1),1e-9)
                    safe=(~blocked[gz,gx].any(axis=1))&(v[:,:,1].min(1)>base+p['min_height'])&(v[:,:,1].max(1)<base+p['max_height'])&(slope>=math.cos(math.radians(p['slope'])))&(area>0.001)
                    if not safe.any():continue
                    entries=[]
                    for group, ids in enumerate(all_groups):
                        ids=ids[safe[ids]]
                        if not len(ids):continue
                        vv=v[ids].reshape(-1,3); lo=vv.min(0);hi=vv.max(0); ar=float(area[ids].sum()); moisture_mean=float(moisture[gz[ids],gx[ids]].mean()/255)
                        # Bounds outward-rounded: no candidate rejected by an inward rounding.
                        entries.append([group,off,len(ids),*np.floor(lo*100)/100,*np.ceil(hi*100)/100,round(ar,3),round(moisture_mean,3)])
                        chunks.append(ids.astype('<i4'));off+=len(ids);area_total+=ar;patches+=1
                    if entries:index[f'{tx}_{tz}']=entries
        folder=dest/iid;folder.mkdir(exist_ok=True);arr=np.concatenate(chunks) if chunks else np.empty(0,dtype='<i4');arr.tofile(folder/'triangles.bin')
        data={'version':cfg['version'],'terrain_sha256':sha(path/'top.bin'),'hydrology_sha256':sha(hp/'wetness.bin'),'wet_sha256':sha(path/'wet.bin'),'profile_geometry':{k:p[k] for k in ['slope','min_height','max_height']},'enabled':p['density']>0,'patch_cells':cells,'triangle_count':off,'index':index}
        (folder/'index.json').write_text(json.dumps(data,separators=(',',':'))+'\n');report.append({'id':iid,'patches':patches,'triangles':off,'eligible_area_m2':round(area_total,1)})
        if verbose: print(report[-1],flush=True)
    (dest/'report.json').write_text(json.dumps(report,indent=2)+'\n');return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--snapshot',type=Path);a=p.parse_args();src=a.snapshot or snapshot();dest=ROOT/'generated/micrograss'/src.name;dest.parent.mkdir(parents=True,exist_ok=True)
    tmp=Path(tempfile.mkdtemp(prefix=src.name+'_',dir=dest.parent))
    try:
        build(src,tmp)
        if dest.exists():
            i=0;backup=dest.with_name(dest.name+'_previous')
            while backup.exists():i+=1;backup=dest.with_name(dest.name+f'_previous{i}')
            dest.rename(backup)
        tmp.rename(dest)
    except BaseException:shutil.rmtree(tmp,ignore_errors=True);raise
