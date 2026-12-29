"""Offline verification of all shipped decorative roots, exact terrain and water, PBR maps and models.
Does not claim rendering, physics or FPS in Godot.
"""
from pathlib import Path
import hashlib, json, sys, tempfile, collections
import numpy as np
from scipy.ndimage import binary_dilation
from scipy.spatial import cKDTree
from PIL import Image
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from bake_vegetation import build,config,sha
from refine_hydrology import topo
from generate_surface_pbr import PARAMS

def hashes(p):return {str(x.relative_to(p)):sha(x) for x in p.rglob('*') if x.is_file()}

def verify_roots(records,ground,blocked,species,cfg,d,sea):
    roots=records[:,:3].astype(float);g=ground.astype(float);t=g[:,:,[0,2]];x=roots[:,[0,2]];tree=cKDTree(t.mean(1));cross=np.cross(g[:,1]-g[:,0],g[:,2]-g[:,0]);cross/=np.linalg.norm(cross,axis=1,keepdims=True);cross*=np.where(cross[:,1:2]<0,-1,1)
    sp=cfg['species'][species];max_slope=sp['slope'];valid_tri=(~blocked.any(1))&(cross[:,1]>=np.cos(np.deg2rad(max_slope))-.000002)&(g[:,:,1]>(d['altitude']+1.2 if d['altitude']>0 else sea+.15)).all(1)
    def match(r,indices):
        tri=t[indices];a=tri[:,:,0,:];e=tri[:,:,1,:]-a;f=tri[:,:,2,:]-a;q=x[r,None,:]-a;det=e[:,:,0]*f[:,:,1]-e[:,:,1]*f[:,:,0]
        with np.errstate(divide='ignore',invalid='ignore'):
            u=(q[:,:,0]*f[:,:,1]-q[:,:,1]*f[:,:,0])/det;v=(e[:,:,0]*q[:,:,1]-e[:,:,1]*q[:,:,0])/det
        y=g[indices,0,1]+u*(g[indices,1,1]-g[indices,0,1])+v*(g[indices,2,1]-g[indices,0,1]);diff=np.abs(y-roots[r,None,1]);normdiff=np.max(np.abs(cross[indices][:,:,[0,2]]-records[r,None,5:7]),axis=2)
        good=(u>=-.00004)&(v>=-.00004)&(u+v<=1.00004)&(diff<=.007)&(normdiff<=.00002)&valid_tri[indices];return good.any(1),np.where(good,diff,np.inf).min(1)
    rem=np.arange(len(roots));max_err=0.
    for k in (12,48,len(g)):
        if not len(rem):break
        kk=min(k,len(g));idx=tree.query(x[rem],k=kk)[1].reshape(len(rem),kk);ok,err=match(rem,idx)
        if ok.any():max_err=max(max_err,float(err[ok].max()))
        rem=rem[~ok]
    assert not len(rem),(d['id'],species,roots[rem[:3]])
    assert (roots[:,1]>(d['altitude']+2 if d['altitude']>0 else sea+.9)-.001).all()
    assert (roots[:,1]-d['altitude']<=sp['max_height']+.001).all()
    assert (records[:,3]>=0).all() and (records[:,3]<=2*np.pi+.00001).all()
    assert (records[:,4]>=sp['scale'][0]-.00001).all() and (records[:,4]<=sp['scale'][1]+.00001).all()
    for mark in d['markers']:
        dist=np.hypot(roots[:,0]-mark['x'],roots[:,2]-mark['z']);assert (dist>=mark['radius']+sp['clearance']*records[:,4]-.001).all(),(d['id'],species,mark['name'])
    return max_err

def check_water(roots,water):
    if not len(roots) or not len(water):return 0
    x=roots[:,[0,2]].astype(float);tree=cKDTree(x);w=water[:,:,[0,2]].astype(float);checked=0
    for t in w:
        a=t[0];e=t[1]-a;f=t[2]-a;det=e[0]*f[1]-e[1]*f[0]
        if abs(det)<1e-10:continue
        center=t.mean(0);rad=np.linalg.norm(t-center,axis=1).max()+.005;indices=tree.query_ball_point(center,rad)
        if not indices:continue
        v=x[indices]-a;u=(v[:,0]*f[1]-v[:,1]*f[0])/det;s=(e[0]*v[:,1]-e[1]*v[:,0])/det;inside=(u>=-1e-7)&(s>=-1e-7)&(u+s<=1+1e-7)
        assert not inside.any(),('root in water footprint',t,x[np.array(indices)[inside]])
        checked+=len(indices)
    return checked

def main():
    cfg=config();D=ROOT/'generated';snap=D/json.loads((D/'active.json').read_text())['snapshot'];hydro=D/'hydrology'/snap.name;veg=D/'vegetation'/snap.name;m=json.loads((snap/'manifest.json').read_text());n=m['resolution'];layouts=[topo(n,l) for l in range(3)];before=hashes(snap);water_before=hashes(hydro);count=0;maxerr=0.;water_checks=0;species_counts=collections.Counter();report=json.loads((veg/'report.json').read_text());assert len(cfg['biomes'])==20 and len(cfg['islands'])==16 and len(cfg['species'])==18
    for d in m['islands']:
        iid=d['id'];p=np.fromfile(snap/iid/'top.bin',dtype='<f4').reshape(d['rows'],d['cols'],3);old=np.fromfile(snap/iid/'wet.bin','u1').reshape(p.shape[:2]);wet=np.fromfile(hydro/iid/'wetness.bin','u1').reshape(p.shape[:2]);blocked=(old>0)|(wet==255)
        if cfg['shore_buffer']>0:blocked=binary_dilation(blocked,iterations=cfg['shore_buffer'])
        vinfo=json.loads((veg/iid/'index.json').read_text());hinfo=json.loads((hydro/iid/'index.json').read_text());assert vinfo['terrain_sha256']==before[iid+'/top.bin'] and vinfo['hydrology_sha256']==water_before[iid+'/wetness.bin'] and vinfo['config_sha256']==sha(ROOT/'resources/vegetation_profiles.json');assert vinfo['record_width']==7
        a=np.fromfile(veg/iid/'instances.bin','<f4').reshape(-1,7);water=np.fromfile(hydro/iid/'water.bin','<f4').reshape(-1,3);assert len(a)==vinfo['records'] and np.isfinite(a).all();spans=[];group_roots={}
        for key,entries in vinfo['index'].items():
            tx,tz,l,tier=key.split('_');tx,tz,l=map(int,(tx,tz,l));assert 0<=tx<d['nx'] and 0<=tz<d['nz'] and 0<=l<=2 and (tier=='coarse' or l==0 and tier=='fine');s,t=layouts[l];x=s[:,0]+tx*n;z=s[:,1]+tz*n;ground=p[z,x][t];blocked_tri=blocked[z,x][t];hk=f'{tx}_{tz}_{l}'
            for name,(off,amount) in entries.items():
                assert name in cfg['species'] and cfg['species'][name]['tier']==tier and amount>0 and off>=0 and off+amount<=len(a);spans.append((off,off+amount));rec=a[off:off+amount];maxerr=max(maxerr,verify_roots(rec,ground,blocked_tri,name,cfg,d,m['sea_level']));species_counts[name]+=amount
                if hk in hinfo['index']:group_roots.setdefault(hk,[]).append(rec[:,:3])
        for key,values in group_roots.items():
            roots=np.concatenate(values);entries=hinfo['index'][key]
            for name,(off,amount) in entries.items():
                if name!='waterfall':water_checks+=check_water(roots,water[off:off+amount].reshape(-1,3,3))
        spans.sort();assert (not spans and not len(a)) or (spans[0][0]==0 and spans[-1][1]==len(a) and all(x[1]==y[0] for x,y in zip(spans[:-1],spans[1:])));count+=len(a);print('PASS roots',iid,len(a),flush=True)
    assert count==sum(x['records'] for x in report['islands']);assert set(species_counts)==set(cfg['species']);print(f'PASS {count} roots in their exact rendered LOD, no wet roots, sea/sky edge, excess slope or reserved areas; max support error {maxerr:.6f} m. Water footprint nearby candidate tests: {water_checks}.',flush=True)
    for name in PARAMS:
        base=ROOT/'assets/terrain/textures';a=np.asarray(Image.open(base/f'{name}.png'));normal=np.asarray(Image.open(base/f'{name}_normal.png'));rough=np.asarray(Image.open(base/f'{name}_roughness.png'));nr=np.asarray(Image.open(base/f'{name}_nr.png'));assert a.shape==normal.shape==nr.shape==(512,512,3) and rough.shape==(512,512);assert np.array_equal(nr[:,:,:2],normal[:,:,:2]) and np.array_equal(nr[:,:,2],rough) and np.std(a)>2 and np.std(rough)>2
        unit=normal.astype(float)/127.5-1;assert np.max(np.abs(np.linalg.norm(unit,axis=-1)-1))<.013
    print('PASS 14 albedo + normal + roughness + packed NR sets; 512x512, matching channels and unit normals.',flush=True)
    files=list((ROOT/'assets/vegetation').glob('*.json'));assert len(files)==26
    for f in files:
        q=json.loads(f.read_text());v=np.array(q['vertices']).reshape(-1,3,3);nn=np.array(q['normals']).reshape(-1,3,3);c=np.array(q['colors']);assert np.isfinite(v).all() and np.isfinite(nn).all() and np.isfinite(c).all() and c.min()>=0 and c.max()<=1 and len(c)==v.size;cross=np.cross(v[:,2]-v[:,0],v[:,1]-v[:,0]);ln=np.linalg.norm(cross,axis=1);assert (ln>1e-9).all(),f;assert ((cross/ln[:,None])*nn[:,0]).sum(1).min()>.96,f
    print('PASS 26 meshes, 18 species and 8 simplified models, valid winding/normals, finite geometry.',flush=True)
    if '--reproduce' in sys.argv:
        with tempfile.TemporaryDirectory() as temp:
            target=Path(temp)/'repeat';build(snap,target,verbose=False);assert hashes(target)==hashes(veg)
        print('PASS independent regeneration is byte-identical.',flush=True)
    assert hashes(snap)==before and hashes(hydro)==water_before;print('PASS original terrain and water unchanged. PENDING Godot compilation/render/physics/FPS.',flush=True)
if __name__=='__main__':main()
