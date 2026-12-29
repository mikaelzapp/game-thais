"""Vegetation sidecar anchored on the *actual* triangles of each terrain LOD.
The same jittered logical candidates are reused across LODs. Reject old wet mask,
refined wet vertices, narrative reserves, sea/sky rim and steep triangles.
"""
from pathlib import Path
import argparse,hashlib,json,math,tempfile,shutil
import numpy as np
from scipy.ndimage import binary_dilation
from scipy.spatial import cKDTree
from refine_hydrology import topo
ROOT=Path(__file__).resolve().parents[1]
CONF=ROOT/'resources/vegetation_profiles.json'

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def config():return json.loads(CONF.read_text())
def locate(s,t,uv):
    tris=s[t].astype(float); cent=tris.mean(axis=1);tree=cKDTree(cent);chosen=np.full(len(uv),-1,int);bary=np.zeros((len(uv),3))
    # Indexing with [candidate,triangle,vertex,component].
    def find(q,idx):
        g=tris[idx];a=g[:,:,0,:];e=g[:,:,1,:]-a;f=g[:,:,2,:]-a;v=q[:,None,:]-a;det=e[:,:,0]*f[:,:,1]-e[:,:,1]*f[:,:,0]
        u=(v[:,:,0]*f[:,:,1]-v[:,:,1]*f[:,:,0])/det;w=(e[:,:,0]*v[:,:,1]-e[:,:,1]*v[:,:,0])/det
        valid=(u>=-1e-9)&(w>=-1e-9)&(u+w<=1+1e-9);best=valid.argmax(1);ok=valid.any(1);r=np.arange(len(q));return ok,idx[r,best],np.stack([1-u[r,best]-w[r,best],u[r,best],w[r,best]],1)
    for k in (16,64,len(t)):
        rem=np.flatnonzero(chosen<0)
        if not len(rem):break
        kk=min(k,len(t));idx=tree.query(uv[rem],k=kk)[1].reshape(len(rem),kk);ok,hit,weights=find(uv[rem],idx);chosen[rem[ok]]=hit[ok];bary[rem[ok]]=weights[ok]
    assert (chosen>=0).all();return chosen,bary

def templates(n,cfg):
    result={}; layouts=[topo(n,l) for l in range(3)]
    for variant in range(4):
      for tier in ('fine','coarse'):
        q=int(cfg['grid_'+tier]);rng=np.random.default_rng(76111+variant*719+(tier=='fine')*591);z,x=np.mgrid[:q,:q];uv=(np.stack([x,z],-1).reshape(-1,2)+rng.uniform(.09,.91,(q*q,2)))*n/q
        for level,(s,t) in enumerate(layouts):
            if tier=='fine' and level:continue
            tid,b=locate(s,t,uv);logical=s[t[tid]];assert np.max(np.abs((logical*b[:,:,None]).sum(1)-uv))<1e-7
            result[variant,tier,level]=(logical,b)
    return result

def profile(d,cfg):
    override=cfg['islands'].get(d['id'],{});return cfg['biomes'][override.get('biome',d['biome'])],float(override.get('density',1))

def tile_records(d,cfg,n,raw,blocked,tx,tz,level,tier,template,sea,density):
    grid,b=template;gx=grid[:,:,0]+tx*n;gz=grid[:,:,1]+tz*n;verts=raw[gz,gx].astype(float)
    pos=(verts*b[:,:,None]).sum(1);cross=np.cross(verts[:,1]-verts[:,0],verts[:,2]-verts[:,0]);length=np.linalg.norm(cross,axis=1);slope=np.degrees(np.arccos(np.clip(np.abs(cross[:,1])/np.maximum(length,1e-8),0,1)))
    # Keep each root away from water and from the perimeter where sky top meets bottom.
    alt=d['altitude']; sky=alt>0; dry=~blocked[gz,gx].any(1);dry&=(verts[:,:,1]>(alt+1.2 if sky else sea+.15)).all(1);dry&=pos[:,1]>(alt+2 if sky else sea+.9)
    # Correct density for distorted sky grids (and for smaller-than-256m chunks).
    logical=(grid[:,1]-grid[:,0]).astype(float);other=(grid[:,2]-grid[:,0]).astype(float);area0=np.abs(logical[:,0]*other[:,1]-logical[:,1]*other[:,0]);ratio=np.clip(np.abs(cross[:,1])/np.maximum(area0,1e-8)/(256/n)**2,0,1)
    p,local_density=profile(d,cfg);weights=p[tier];count=len(pos)
    if not weights or p[tier+'_density']<=0:return {}
    rng=np.random.default_rng(np.random.SeedSequence([int(d['seed']),tx,tz,0 if tier=='fine' else 1]));r=rng.random((count,6));names=list(weights);cdf=np.cumsum(list(weights.values()))/sum(weights.values());chosen=np.array(names,dtype="U16")[np.minimum(np.searchsorted(cdf,r[:,0]),len(names)-1)]
    # Stable macro patches in local world coordinates, independent of chunk boundaries.
    xx=pos[:,0];zz=pos[:,2];phase=d['seed']*.001;patch=(np.sin(xx/32+np.sin(zz/54+phase)*2.1)+np.cos(zz/49+np.sin(xx/72)*1.4)+2)/4
    cluster=.38+.62*patch if tier=='coarse' else .44+.56*patch
    prob=np.clip(float(p[tier+'_density'])*local_density*float(cfg['global_density'])*density*ratio*cluster,0,1)
    dry&=r[:,1]<prob
    if tier=='fine':
        dry&=pos[:,1]-alt<=p.get('fine_max_height',9999)
        # Low, dry beach strips use coastal grasses instead of forest flowers.
        if not sky and d['biome'] not in ('vulcanico','cinzas','neve','pantano'):
            chosen[(pos[:,1]-sea<cfg['coast_height']) & (r[:,2]<.68)]='coastal'
        if d['biome']=='pantano':
            # Reeds prefer the low dry margins, not high uplands.
            chosen[(chosen=='reed')&(pos[:,1]>alt+45)]='tuft'
    if level==2:
        # Only larger silhouettes, same deterministic subset of candidates.
        dry&=(r[:,3]<.40)&np.isin(chosen,['pine','conifer','oak','ancient','bamboo','palm','dead_tree','rock','crystal'])
    out={}
    for name in sorted(set(chosen)):
        s=cfg['species'][name];sel=dry&(chosen==name)&(slope<=s['slope'])&(pos[:,1]-alt<=s['max_height']);scale=s['scale'][0]+r[:,4]*(s['scale'][1]-s['scale'][0]);
        for mark in d['markers']:
            sel&=(pos[:,0]-mark['x'])**2+(pos[:,2]-mark['z'])**2>(mark['radius']+s['clearance']*scale)**2
        # Fine specimens on very steep surrounding slopes are not useful; center is on the exact triangle.
        if sel.any():
            normals=cross[sel]/length[sel,None];normals*=np.where(normals[:,1:2]<0,-1,1)
            out[name]=np.column_stack([pos[sel],r[sel,5]*2*np.pi,scale[sel],normals[:,0],normals[:,2]]).astype('<f4')
    return out

def build(snapshot,dest=None,verbose=True):
    snapshot=Path(snapshot);m=json.loads((snapshot/'manifest.json').read_text());cfg=config();n=int(m['resolution']);tab=templates(n,cfg);hydro=ROOT/'generated/hydrology'/snapshot.name
    dest=Path(dest) if dest else ROOT/'generated/vegetation'/snapshot.name;dest.parent.mkdir(parents=True,exist_ok=True);tmp=Path(tempfile.mkdtemp(prefix=dest.name+'_',dir=dest.parent));report={'version':cfg['version'],'snapshot':snapshot.name,'config_sha256':sha(CONF),'islands':[]}
    try:
        for d in m['islands']:
            name=d['id'];path=snapshot/name;hp=hydro/name;info=json.loads((hp/'index.json').read_text());assert info['terrain_sha256']==sha(path/'top.bin');p=np.fromfile(path/'top.bin',dtype='<f4').reshape(d['rows'],d['cols'],3);oldwet=np.fromfile(path/'wet.bin',dtype='u1').reshape(p.shape[:2]);newwet=np.fromfile(hp/'wetness.bin',dtype='u1').reshape(p.shape[:2]);blocked=binary_dilation((oldwet>0)|(newwet==255),iterations=int(cfg['shore_buffer'])) if cfg['shore_buffer']>0 else (oldwet>0)|(newwet==255)
            folder=tmp/name;folder.mkdir();index={};total=0;counts={};levels=[0]*3
            with (folder/'instances.bin').open('wb') as f:
                for tz in range(d['nz']):
                    for tx in range(d['nx']):
                        variant=(tx*37+tz*17+int(d['seed']))%4
                        for level in range(3):
                            for tier in ('coarse','fine') if level==0 else ('coarse',):
                                values=tile_records(d,cfg,n,p,blocked,tx,tz,level,tier,tab[variant,tier,level],m['sea_level'],m.get('vegetation_density',1.0))
                                key=f'{tx}_{tz}_{level}_{tier}'
                                for species,a in values.items():
                                    index.setdefault(key,{})[species]=[total,len(a)];a.tofile(f);total+=len(a);levels[level]+=len(a);counts[species]=counts.get(species,0)+len(a)
            index_obj={'version':cfg['version'],'terrain_sha256':sha(path/'top.bin'),'hydrology_sha256':sha(hp/'wetness.bin'),'config_sha256':sha(CONF),'records':total,'record_width':7,'index':index}
            (folder/'index.json').write_text(json.dumps(index_obj,separators=(',',':')))
            entry={'id':name,'records':total,'counts_by_lod':levels,'species':counts};report['islands'].append(entry)
            if verbose: print(name,entry,flush=True)
        (tmp/'report.json').write_text(json.dumps(report,indent=2));
        if dest.exists():
            backup=dest.with_name(dest.name+'_previous');i=1
            while backup.exists():backup=dest.with_name(dest.name+f'_previous{i}');i+=1
            dest.rename(backup)
        tmp.rename(dest)
    except BaseException:shutil.rmtree(tmp,ignore_errors=True);raise
    return report
if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--snapshot',type=Path);a=parser.parse_args();s=a.snapshot or ROOT/'generated'/json.loads((ROOT/'generated/active.json').read_text())['snapshot'];build(s)
