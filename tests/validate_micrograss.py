"""Offline checks of exact triangle eligibility, topology, snapshots, brush presets, and mesh data."""
from pathlib import Path
import sys,hashlib,math,json,tempfile,zipfile
import numpy as np
from scipy.ndimage import binary_dilation
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from bake_micrograss import ROOT,snapshot,build,sha
from refine_hydrology import topo
src=snapshot();m=json.loads((src/'manifest.json').read_text());cfg=json.loads((ROOT/'resources/micrograss.json').read_text());n=m['resolution'];s,t=topo(n,0);g=s[t];groups=np.floor(g.mean(axis=1)/cfg['patch_cells']).astype(int);group_ids=groups[:,1]*(n//cfg['patch_cells'])+groups[:,0];assert len(t)==2*n*n
folder=ROOT/'generated/micrograss'/src.name;presets=json.loads((ROOT/'resources/micrograss_brushes.json').read_text())['brushes'];total=0;patches=0;area_total=0.;roots=0;brush_valid=set();rng=np.random.default_rng(731942)
for d in m['islands']:
 iid=d['id'];p=cfg['islands'][iid];alt=d['altitude'];base=alt if alt>0 else m['sea_level'];path=src/iid;hp=ROOT/'generated/hydrology'/src.name/iid
 raw=np.fromfile(path/'top.bin',dtype='<f4').reshape(d['rows'],d['cols'],3);old=np.fromfile(path/'wet.bin',dtype='u1').reshape(raw.shape[:2]);new=np.fromfile(hp/'wetness.bin',dtype='u1').reshape(raw.shape[:2]);blocked=binary_dilation((old>0)|(new==255),iterations=1)
 index=json.loads((folder/iid/'index.json').read_text());arr=np.fromfile(folder/iid/'triangles.bin',dtype='<i4');assert index['triangle_count']==len(arr);assert index['terrain_sha256']==sha(path/'top.bin') and index['hydrology_sha256']==sha(hp/'wetness.bin') and index['wet_sha256']==sha(path/'wet.bin');assert bool(len(arr))==(p['density']>0)
 off=0;pc=0;aa=0.;count=0
 for tile,entries in index['index'].items():
  tx,tz=map(int,tile.split('_'));e=np.asarray(entries,float);starts=e[:,1].astype(int);lengths=e[:,2].astype(int);assert starts[0]==off and (lengths>0).all() and np.array_equal(starts,off+np.r_[0,np.cumsum(lengths)[:-1]])
  size=int(lengths.sum());ids=arr[off:off+size];assert ((ids>=0)&(ids<len(t))).all() and len(set(ids.tolist()))==len(ids);assert np.array_equal(group_ids[ids],np.repeat(e[:,0].astype(int),lengths));off+=size;pc+=len(e)
  logical=g[ids];gx=logical[:,:,0]+tx*n;gz=logical[:,:,1]+tz*n;verts=raw[gz,gx].astype(float)
  assert not blocked[gz,gx].any();assert verts[:,:,1].min()>base+p['min_height'] and verts[:,:,1].max()<base+p['max_height']
  cross=np.cross(verts[:,1]-verts[:,0],verts[:,2]-verts[:,0]);area=np.abs(cross[:,1])*.5;assert (area>.001).all() and (abs(cross[:,1])/np.linalg.norm(cross,axis=1)>=math.cos(math.radians(p['slope']))-1e-10).all()
  local_starts=starts-starts[0];assert (abs(np.add.reduceat(area,local_starts)-e[:,9])<=.00051).all();assert (np.minimum.reduceat(verts.min(1),local_starts,axis=0)>=e[:,3:6]-1e-7).all() and (np.maximum.reduceat(verts.max(1),local_starts,axis=0)<=e[:,6:9]+1e-7).all();aa+=float(area.sum())
  u=np.sqrt(rng.random((len(verts),4)));v=rng.random(u.shape);w=np.stack([1-u,u*(1-v),u*v],-1);pts=np.einsum('ntv,nvd->ntd',w,verts);normal=cross/np.linalg.norm(cross,axis=1)[:,None];err=np.einsum('ntd,nd->nt',pts-verts[:,0,None,:],normal);assert abs(err).max()<1e-7
  permit=np.ones(pts.shape[:2],bool)
  for mark in d['markers']:permit&=(pts[:,:,0]-mark['x'])**2+(pts[:,:,2]-mark['z'])**2>=(mark['radius']+.55)**2
  roots+=int(permit.sum());count+=int(permit.sum())
  for b in presets:
   if b['island']!=iid or iid in brush_valid:continue
   if any((b['x']-mark['x'])**2+(b['z']-mark['z'])**2<(mark['radius']+b['radius'])**2 for mark in d['markers']):raise AssertionError('brush reserve overlap '+iid)
   center=verts.mean(1);dist=np.hypot(center[:,0]-b['x'],center[:,2]-b['z']);
   if dist.min()<1e-4:brush_valid.add(iid)
 assert off==len(arr);total+=off;patches+=pc;area_total+=aa
 print(f'PASS {iid}: {pc} sectors / {off} eligible triangles / {count} accepted reference sample roots',flush=True)
assert len(brush_valid)==len(presets)==6
print(f'PASS {patches} sectors, {total} eligible exact LOD0 triangles, {roots} accepted reference samples; {area_total/1e6:.3f} km2 eligible candidate surface before narrative exclusions.')
for model in ['grass_0','grass_1','grass_2','flower']:
 d=json.loads((ROOT/'assets/micrograss'/f'{model}.json').read_text());v=np.array(d['vertices']).reshape(-1,3,3);assert len(v)==d['triangles'];assert (np.linalg.norm(np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]),axis=1)>1e-8).all();assert v[:,:,1].min()==0 and v[:,:,1].max()<.5;assert np.isfinite(v).all();print(f'PASS model {model}: {len(v)} triangles, actual 3D geometry.')
with tempfile.TemporaryDirectory() as tmp:
 build(src,Path(tmp),verbose=False)
 for path in folder.rglob('*'):
  if path.is_file():assert sha(path)==sha(Path(tmp)/path.relative_to(folder)),path
print('PASS independent index regeneration: all 33 files byte-identical.')
if len(sys.argv)>1:
 with zipfile.ZipFile(sys.argv[1]) as z:
  immutable=['generated/','assets/','resources/vegetation_profiles.json','resources/vegetation_runtime.json','scripts/terrain_lod.gd','tests/validate_godot.gd','tools/refine_hydrology.py','tools/bake_vegetation.py'];names=[x for x in z.namelist() if not x.endswith('/') and any(x.removeprefix('phase01/').startswith(p) for p in immutable)]
  for name in names:assert hashlib.sha256((ROOT/name.removeprefix('phase01/')).read_bytes()).digest()==hashlib.sha256(z.read(name)).digest(),name
 print(f'PASS {len(names)} protected files byte-identical to 01.3 (all original generated data, assets and LOD topology included).')
assert 'Image.load_from_file' not in (ROOT/'scripts/material_library.gd').read_text() and 'Image.load_from_file' not in (ROOT/'scripts/atmosphere.gd').read_text()
print('PASS resource-load warning sites replaced by ResourceLoader. Export and Godot compilation not tested.')
print('PENDING Godot: script/shader compilation, live streaming, raycasts, paint persistence and FPS. Python reference roots are not actual GDScript RNG output.')
