"""Offline reference checks of the 01.5.1 algorithms, not a Godot execution."""
from pathlib import Path
import hashlib, json, math, sys, zipfile, subprocess
import numpy as np
from scipy.ndimage import binary_dilation
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from refine_hydrology import topo
P=ROOT/'generated'/json.loads((ROOT/'generated/active.json').read_text())['snapshot'];M=json.loads((P/'manifest.json').read_text());CFG=json.loads((ROOT/'resources/carpet_grass.json').read_text());N=M['resolution'];G=CFG['grids'];CELL=CFG['cell_size'];profiles=CFG['islands'];assert len(M['islands'])==16
L=[topo(N,i) for i in range(4)];s0,t0=L[0];logical=s0[t0];counts=[0]*4;newcounts=[0]*4;maxerr=0.;chunks=0;roots=0;cases=0;density_values=[]
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def hash32(x):
 x=np.asarray(x,dtype=np.int64)&0xffffffff;x=((x^(x>>16))*0x45d9f3b)&0xffffffff;x=((x^(x>>16))*0x45d9f3b)&0xffffffff;return (x^(x>>16))&0xffffffff

def lattice(ix,iz,level,seed):
 g=G[level];step=G[0]//g;xx,zz=np.meshgrid(np.arange(g),np.arange(g));ix=ix*G[0]+xx.ravel()*step;iz=iz*G[0]+zz.ravel()*step;h=hash32(ix*73856093^iz*19349663^seed);h2=hash32(h^0x1729abcd);h3=hash32(h2^0x3a17b52d);spacing=CELL/G[0]
 x=(ix+.15+(h&65535)/65535*.70)*spacing;z=(iz+.15+((h>>16)&65535)/65535*.70)*spacing
 return x,z,h2,h3

def smoothstep(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)

def roots_in_cell(vv,ix,iz,d,prof,level=0,erase=False):
 seed=M['seed']+d['seed']*104729;x,z,h2,h3=lattice(ix,iz,level,seed);height=np.full(x.shape,np.nan);tri_hit=np.full(x.shape,-1,int)
 for j,t in enumerate(vv):
  a,b,c=t;ab=b-a;ac=c-a;det=ab[0]*ac[2]-ab[2]*ac[0];u=((x-a[0])*ac[2]-(z-a[2])*ac[0])/det;v=(ab[0]*(z-a[2])-ab[2]*(x-a[0]))/det;inside=(u>=0)&(v>=0)&(u+v<=1)&np.isnan(height);height[inside]=a[1]+u[inside]*ab[1]+v[inside]*ac[1];tri_hit[inside]=j
 prob=np.clip(prof['coverage']*(.84+.14*prof['humidity'])*(.96+.04*np.sin(x*.17+np.sin(z*.10)*1.8))*(1-.16*smoothstep(.35,.92,np.sin(x*1.37+np.sin(z*.91))*np.sin(z*1.09))),0,1);ok=np.isfinite(height)&((h2&65535)/65535<prob)
 for mark in d['markers']:ok&=(x-mark['x'])**2+(z-mark['z'])**2>=(mark['radius']+.55)**2
 if erase:ok[:]=False
 return np.c_[x[ok],height[ok],z[ok]],tri_hit[ok],(.45+.675*((h2[ok]>>16)&65535)/65535)*.04

for d in M['islands']:
 iid=d['id'];prof=profiles[iid];sky=d['altitude']>0;top=np.fromfile(P/iid/'top.bin','<f4').reshape(d['rows'],d['cols'],3);surfs=[top]+([np.fromfile(P/iid/'bottom.bin','<f4').reshape(top.shape)] if sky else [])
 # Every original triangle of every chunk. Split on the original plane; all old edges untouched.
 for tz in range(d['nz']):
  for tx in range(d['nx']):
   chunks+=1
   for level,(s,t) in enumerate(L):
    for surface in surfs:
     v=surface[tz*N+s[:,1],tx*N+s[:,0]][t];n=len(v);counts[level]+=n
     if level>1:newcounts[level]+=n;continue
     a=v if level==0 else v[::2];cent=a.mean(axis=1,dtype=np.float32).astype(float);a=a.astype(float);ab=a[:,1]-a[:,0];ac=a[:,2]-a[:,0];cross=np.cross(ab,ac);norm=np.linalg.norm(cross,axis=1);assert (norm>1e-7).all()
     err=np.abs(np.einsum('ij,ij->i',cent-a[:,0],cross))/norm;maxerr=max(maxerr,float(err.max()));assert err.max()<.001
     # Three subfaces with inherited orientation. Their union has same projected area.
     c1=np.cross(a[:,1]-a[:,0],cent-a[:,0]);c2=np.cross(a[:,2]-a[:,1],cent-a[:,1]);c3=np.cross(a[:,0]-a[:,2],cent-a[:,2]);assert min(np.einsum('ij,ij->i',c1,cross).min(),np.einsum('ij,ij->i',c2,cross).min(),np.einsum('ij,ij->i',c3,cross).min())>0
     assert np.allclose(c1+c2+c3,cross,rtol=1e-7,atol=1e-7);newcounts[level]+=n+2*len(a)
 if prof['coverage']<=0:
  print(f'PASS {iid}: carpet disabled, geometry preserved',flush=True);continue
 folder=ROOT/'generated/micrograss'/P.name/iid;src=json.loads((folder/'index.json').read_text());arr=np.fromfile(folder/'triangles.bin','<i4');hp=ROOT/'generated/hydrology'/P.name/iid;assert src['terrain_sha256']==sha(P/iid/'top.bin') and src['hydrology_sha256']==sha(hp/'wetness.bin')
 wet=np.fromfile(P/iid/'wet.bin','u1').reshape(top.shape[:2]);moist=np.fromfile(hp/'wetness.bin','u1').reshape(top.shape[:2]);blocked=binary_dilation((wet>0)|(moist==255),iterations=1);chosen=False
 for tile,entries in src['index'].items():
  tx,tz=map(int,tile.split('_'));ids=np.concatenate([arr[int(e[1]):int(e[1])+int(e[2])] for e in entries]);gg=logical[ids];gx=gg[:,:,0]+tx*N;gz=gg[:,:,1]+tz*N;vv=top[gz,gx].astype(float);cross=np.cross(vv[:,1]-vv[:,0],vv[:,2]-vv[:,0]);slope=np.abs(cross[:,1])/np.maximum(np.linalg.norm(cross,axis=1),1e-9);valid=(slope>=math.cos(math.radians(prof['max_slope'])))&(~blocked[gz,gx].any(axis=1))
  if not sky:valid&=vv[:,:,1].min(1)>=M['sea_level']+prof['beach_height']*.65
  vv=vv[valid]
  if not len(vv):continue
  centers=vv.mean(1);allowed=np.ones(len(centers),bool)
  for mark in d['markers']:allowed&=(centers[:,0]-mark['x'])**2+(centers[:,2]-mark['z'])**2>=(mark['radius']+4)**2
  for center in centers[allowed][:8]:
   ix,iz=np.floor(center[[0,2]]/CELL).astype(int);lo=vv[:,:, [0,2]].min(1);hi=vv[:,:, [0,2]].max(1);overlap=(hi[:,0]>=ix*CELL)&(lo[:,0]<=(ix+1)*CELL)&(hi[:,1]>=iz*CELL)&(lo[:,1]<=(iz+1)*CELL);tris=vv[overlap]
   p,h,heights=roots_in_cell(tris,ix,iz,d,prof)
   if len(p)<100:continue
   p2,h2,hgt2=roots_in_cell(tris,ix,iz,d,prof);assert np.array_equal(p,p2) and np.array_equal(h,h2) and np.array_equal(heights,hgt2)
   assert heights.min()>=.017999 and heights.max()<=.045001
   tri=tris[h];cross=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]);err=np.abs(np.einsum('ij,ij->i',p-tri[:,0],cross))/np.linalg.norm(cross,axis=1);assert err.max()<1e-8
   assert not len(roots_in_cell(tris,ix,iz,d,prof,erase=True)[0]);near=set(map(tuple,p[:,[0,2]]));far=roots_in_cell(tris,ix,iz,d,prof,level=2)[0];assert all(tuple(x) in near for x in far[:,[0,2]])
   roots+=len(p);cases+=1;density_values.append(len(p)/CELL**2);chosen=True;print(f'PASS {iid}: {len(p)} individual reference blades in 16m² cell, {len(far)} far subset, heights {heights.min()*100:.2f}–{heights.max()*100:.2f} cm, no water/reservations',flush=True);break
  if chosen:break
 assert chosen,iid
assert chunks==2252 and cases==sum(p['coverage']>0 for p in profiles.values()) and newcounts[0]==3*counts[0] and newcounts[1]==2*counts[1] and newcounts[2:]==counts[2:]
print(f'PASS {chunks} chunks, original vs refined triangles by LOD (all island chunks, not simultaneous): {counts} -> {newcounts}; max centroid plane rounding error {maxerr:.7f}m.')
print(f'PASS {cases} representative dry cells, {roots} deterministic near blade roots, observed density range {min(density_values):.1f}–{max(density_values):.1f} roots/m²; nested far LOD and erase tested.')
print(f'Nominal candidate density {[(g/CELL)**2 for g in G]} blades/m²; configured quotas {CFG["max_instances"]} candidates, {CFG["max_triangles"]} triangles, {CFG["max_cells"]} cells; actual FPS unmeasured.')
# Derived model and detail texture reproducible. Original rock asset unchanged.
rock=ROOT/'assets/detail/rock_near.json';tex=ROOT/'assets/terrain/textures/carpet_detail.png';rh,th=sha(rock),sha(tex)
for tool in ['generate_detail_rocks.py','generate_carpet_detail.py']:subprocess.run([sys.executable,str(ROOT/'tools'/tool)],check=True)
assert sha(rock)==rh and sha(tex)==th
r=json.loads(rock.read_text());v=np.array(r['vertices']).reshape(-1,3,3);assert r['source_faces']==84 and len(v)==336 and (np.linalg.norm(np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]),axis=1)>1e-9).all()
print('PASS detailed rocks 84 -> 336 faces; new projected vertices, deterministic texture and rock assets.')
if len(sys.argv)>1:
 with zipfile.ZipFile(sys.argv[1]) as z:
  protected=('generated/','assets/','scripts/terrain_lod.gd','resources/vegetation_profiles.json','resources/vegetation_runtime.json','resources/atmosphere.json','resources/micrograss_brushes.json','tools/bake_micrograss.py','tests/validate_godot.gd','tools/refine_hydrology.py')
  names=[x for x in z.namelist() if not x.endswith('/') and x.removeprefix('phase01/').startswith(protected)]
  for name in names:assert hashlib.sha256((ROOT/name.removeprefix('phase01/')).read_bytes()).digest()==hashlib.sha256(z.read(name)).digest(),name
 print(f'PASS {len(names)} protected existing files byte-identical to baseline (including snapshot, hydro, vegetation, original assets).')
print('PENDING actual GDScript/shader compilation, MultiMesh rendering, raycast, persistence and FPS: run VALIDAR_TAPETE.bat and visual check.')
