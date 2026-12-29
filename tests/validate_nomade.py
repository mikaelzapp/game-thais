"""Offline audit: assets, exact existing anchors, dry support, LODs, isolation. Not a GPU test."""
from pathlib import Path
import json, hashlib, sys, zipfile, subprocess
import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation
from scipy.spatial import cKDTree
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'));sys.path.insert(0,str(ROOT/'tests'))
from refine_hydrology import topo
from validate_vegetation import verify_roots,check_water
from bake_vegetation import config

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
base=ROOT/'generated/snapshots/v001';manifest=json.loads((base/'manifest.json').read_text());d=next(x for x in manifest['islands'] if x['id']=='nomade');assert (d['seed'],d['width'],d['depth'],d['nx']*d['nz'])==(12001,600,500,6)
assert len(manifest['islands'])==16 and sum(x['nx']*x['nz'] for x in manifest['islands'])==2252
assert [x['radius'] for x in d['markers']]==[35,25,25,15]
assets=ROOT/'assets/nomade';am=json.loads((assets/'manifest.json').read_text());layers=am['terrain_layers'];assert len(layers)==13
for name in layers+['bark']:
 a=np.asarray(Image.open(assets/'textures'/f'{name}_ah.png'));b=np.asarray(Image.open(assets/'textures'/f'{name}_nra.png'));assert a.shape==b.shape==(1024,1024,4);assert np.std(a[:,:,:3])>5 and np.std(a[:,:,3])>15 and np.std(b[:,:,2])>2 and b[:,:,3].min()>0
 h=a[:,:,3].astype(float)/255;dx=(np.roll(h,-1,1)-np.roll(h,1,1))*.72;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*.72;nz=np.sqrt(1+dx**2+dy**2);actual=b[:,:,:2].astype(float)/127.5-1;expected=np.stack([dx/nz,dy/nz],axis=-1);assert np.abs(actual-expected).max()<.015
 # The periodic field has no exceptional jumps along wrapping edges.
 for axis in [0,1]:
  v=np.abs(np.diff(a.astype(float),axis=axis));seam=np.abs(np.take(a.astype(float),0,axis=axis)-np.take(a.astype(float),-1,axis=axis));assert seam.mean()<v.mean()*3+.4,(name,axis)
print('PASS 13 terrain + bark material sets: 28 packed RGBA maps 1024x1024, height-correlated normal slopes, roughness and AO; periodic edge continuity.')
for kind in ['pine','oak']:
 a=np.asarray(Image.open(assets/'textures'/f'{kind}_foliage.png'));assert a.shape==(512,512,4) and .10<(a[:,:,3]>100).mean()<.8
models={};count=0
for key,n in am['mesh_triangles'].items():
 a=np.fromfile(assets/'models'/f'{key}.bin','<f4').reshape(-1,12);assert len(a)==n*3 and np.isfinite(a).all();v=a[:,:3].reshape(-1,3,3);ar=np.linalg.norm(np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]),axis=1);assert ar.min()>1e-10,(key,ar.min());assert np.abs(np.linalg.norm(a[:,3:6],axis=1)-1).max()<2e-5;assert np.min(a[:,8:11])>=0 and np.max(a[:,8:11])<=1;assert (a[:,11].reshape(-1,3)==a[:,11].reshape(-1,3)[:,0:1]).all();models[key]=a;count+=n
for kind in ['pine','oak','grass']:
 for v in range(8 if kind=='grass' else 4):
  keys=[f'{kind}_{v}_{i}' for i in range(3)];assert am['mesh_triangles'][keys[0]]>am['mesh_triangles'][keys[1]]>am['mesh_triangles'][keys[2]]
  if kind=='grass':assert 0<=models[keys[0]][:,1].min()<.001 and .05<=models[keys[0]][:,1].max()<=.55
  else:assert models[keys[0]][:,1].min()<-1 and (models[keys[0]][:,11]==1).sum()>100
print(f'PASS {len(models)} original mesh variants / LOD files, {count} triangles in asset bank, nondegenerate faces, unit normals, valid material IDs; 4 pines, 4 oaks, 8 grass varieties, 3 rocks and 3 ground details.')
raw=np.fromfile(base/'nomade/top.bin','<f4').reshape(d['rows'],d['cols'],3);hdir=ROOT/'generated/hydrology/v001/nomade';wet=np.fromfile(base/'nomade/wet.bin','u1').reshape(raw.shape[:2]);moist=np.fromfile(hdir/'wetness.bin','u1').reshape(raw.shape[:2]);vcfg=config();blocked=binary_dilation((wet>0)|(moist==255),iterations=vcfg['shore_buffer']);n=manifest['resolution'];layouts=[topo(n,l) for l in range(4)]
for l,(s,t) in enumerate(layouts):
 for z in range(d['nz']):
  for x in range(d['nx']):
   g=raw[z*n+s[:,1],x*n+s[:,0]][t];assert np.linalg.norm(np.cross(g[:,1]-g[:,0],g[:,2]-g[:,0]),axis=1).min()>1e-7
print('PASS all 6 Nomade chunks x 4 terrain LODs; no degenerate terrain faces.')
vdir=ROOT/'generated/vegetation/v001/nomade';vi=json.loads((vdir/'index.json').read_text());rec=np.fromfile(vdir/'instances.bin','<f4').reshape(-1,7);hyd=json.loads((hdir/'index.json').read_text());water=np.fromfile(hdir/'water.bin','<f4').reshape(-1,3);checked=0;maxerr=0.;tree_records=0;tree0=0
for key,entries in vi['index'].items():
 x,z,l,tier=key.split('_');x,z,l=map(int,(x,z,l));s,t=layouts[l];gx=x*n+s[:,0];gz=z*n+s[:,1];ground=raw[gz,gx][t];bt=blocked[gz,gx][t]
 for kind,(off,amount) in entries.items():
  r=rec[off:off+amount];maxerr=max(maxerr,verify_roots(r,ground,bt,kind,vcfg,d,manifest['sea_level']));checked+=amount
  if kind in ['pine','oak']:
   tree_records+=amount;tree0+=amount if l==0 else 0
  for k,(offw,numw) in hyd['index'].get(f'{x}_{z}_{l}',{}).items():
   if k!='waterfall':check_water(r[:,:3],water[offw:offw+numw].reshape(-1,3,3))
assert checked==len(rec)==4833
print(f'PASS {checked} existing decoration anchors, {tree_records} tree LOD records ({tree0} LOD0); exact support max error {maxerr:.7f} m, no water or narrative exclusions in reference data.')
# Check root tips of every possible new tree variant on the original LOD surface.
# This checks the buried tip rings, not every intermediate point along the visible root/crown.
def heights_at(g,q):
 xy=g[:,:,[0,2]].astype(float);tree=cKDTree(xy.mean(1));out=np.full(len(q),np.nan);rem=np.arange(len(q))
 for k in [12,48,128]:
  if not len(rem):break
  ix=tree.query(q[rem],k=min(k,len(g)))[1];t=xy[ix];a=t[:,:,0,:];e=t[:,:,1,:]-a;f=t[:,:,2,:]-a;p=q[rem,None,:]-a;det=e[:,:,0]*f[:,:,1]-e[:,:,1]*f[:,:,0]
  u=(p[:,:,0]*f[:,:,1]-p[:,:,1]*f[:,:,0])/det;v=(e[:,:,0]*p[:,:,1]-e[:,:,1]*p[:,:,0])/det;good=(u>=-1e-6)&(v>=-1e-6)&(u+v<=1+1e-6);h=g[ix,0,1]+u*(g[ix,1,1]-g[ix,0,1])+v*(g[ix,2,1]-g[ix,0,1]);found=good.any(1);first=np.argmax(good,1);out[rem[found]]=h[np.arange(len(rem))[found],first[found]];rem=rem[~found]
 assert not len(rem),'root tip outside terrain'
 return out
root_count=0;worst=-1e9
for lod in [0,1]:
 s,t=layouts[lod];g=np.concatenate([raw[z*n+s[:,1],x*n+s[:,0]][t] for z in range(d['nz']) for x in range(d['nx'])]);positions=[]
 for key,entries in vi['index'].items():
  tx,tz,l,tier=key.split('_');l=int(l)
  if l!=lod:continue
  for kind in ['pine','oak']:
   if kind not in entries:continue
   off,amount=entries[kind]
   for variant in range(4):
    mesh=models[f'{kind}_{variant}_{lod}'];tips=np.unique(mesh[mesh[:,1]<-.90,:3],axis=0);assert len(tips)>0
    for r in rec[off:off+amount]:
     # Godot Basis(Vector3.UP, angle): x'=cos*x+sin*z, z'=-sin*x+cos*z.
     cs,sn=np.cos(r[3]),np.sin(r[3]);q=tips.copy();q[:,0]=cs*tips[:,0]+sn*tips[:,2];q[:,2]=-sn*tips[:,0]+cs*tips[:,2];q=q*r[4]+r[:3];q[:,1]-=.035*r[4];positions.append(q)
 if positions:
  q=np.concatenate(positions);hy=heights_at(g,q[:,[0,2]]);gap=q[:,1]-hy;worst=max(worst,float(gap.max()));root_count+=len(q)
print(f'Root endpoint audit: {root_count} vertices over every tree variant at original near/intermediate anchors; maximum tip elevation relative to terrain {worst:.4f} m.')
assert worst<=.02, f'root tips above terrain: {worst:.4f}m'

# All dry index triangles remain valid. Independent barycentric reference samples, never claim actual runtime placement.
mdir=ROOT/'generated/micrograss/v001/nomade';mi=json.loads((mdir/'index.json').read_text());ids=np.fromfile(mdir/'triangles.bin','<i4');assert len(ids)==mi['triangle_count'];mc=json.loads((ROOT/'resources/micrograss.json').read_text())['islands']['nomade'];dry=binary_dilation((wet>0)|(moist==255),iterations=1);s,t=layouts[0];samples=[];rgen=np.random.default_rng(12001);ntri=0
for tile,entries in mi['index'].items():
 x,z=map(int,tile.split('_'));gx=x*n+s[:,0];gz=z*n+s[:,1];ground=raw[gz,gx][t];bt=dry[gz,gx][t]
 for e in entries:
  inds=ids[int(e[1]):int(e[1])+int(e[2])];g=ground[inds];assert not bt[inds].any();assert g[:,:,1].min()>mc['min_height']-.001;cross=np.cross(g[:,1]-g[:,0],g[:,2]-g[:,0]);assert (np.abs(cross[:,1])/np.linalg.norm(cross,axis=1)>=np.cos(np.deg2rad(mc['slope']))-1e-6).all();ntri+=len(g)
  w=rgen.dirichlet([1,1,1],(len(g),4));p=np.einsum('ijk,ikl->ijl',w,g).reshape(-1,3);ok=np.ones(len(p),bool)
  for mark in d['markers']:ok&=np.hypot(p[:,0]-mark['x'],p[:,2]-mark['z'])>=mark['radius']+.55
  samples.append(p[ok])
p=np.concatenate(samples);check_water(p,water[:414].reshape(-1,3,3));assert ntri==len(ids)
print(f'PASS {ntri} eligible dry triangles and {len(p)} independent barycentric reference roots outside reservations; no LOD0 lake footprint intersection.')
# Camera ground coordinates are actual raster vertices or markers, including lake approach.
points=json.loads((ROOT/'resources/nomade/inspection_points.json').read_text());assert len(points)==10;flat=raw.reshape(-1,3)
for q in points:
 assert np.min(np.linalg.norm(flat-np.array(q['base_local']),axis=1))<.002
 assert q['camera_local'][1]>q['base_local'][1]
print('PASS 10 inspection points anchored to original terrain/markers.')
# Model-only independent repeat. Never writes snapshots or vegetation sidecars.
old={p.name:sha(p) for p in (assets/'models').glob('*.bin')};subprocess.run([sys.executable,str(ROOT/'tools/generate_nomade.py'),'--models-only'],check=True);assert old=={p.name:sha(p) for p in (assets/'models').glob('*.bin')};print('PASS deterministic model regeneration (57 models).')
if len(sys.argv)>1:
 with zipfile.ZipFile(sys.argv[1]) as z:
  paths=[x for x in z.namelist() if not x.endswith('/') and x.removeprefix('phase01/').startswith(('generated/','assets/','resources/','scenes/','project.godot','scripts/terrain_','scripts/material_library.gd','scripts/vegetation_library.gd','scripts/atmosphere.gd'))]
  for path in paths:
   q=ROOT/path.removeprefix('phase01/');assert hashlib.sha256(z.read(path)).hexdigest()==sha(q),path
  print(f'PASS SHA-256 {len(paths)} protected baseline files, including all prior terrain, water, vegetation data, shaders, global profiles, scenes and original assets.')
print('PENDING Godot graphics, compilation, raycasts, runtime isolation, complete root/foliage visual inspection on irregular slopes, screenshot and performance; offline reference only.')
