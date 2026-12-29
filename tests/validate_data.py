"""Offline geometry verification. Not a Godot runtime test."""
from pathlib import Path
import sys,json,numpy as np,itertools,math,hashlib
from scipy import ndimage
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'));from generate import gen
D=ROOT/'generated';P=D/json.loads((D/'active.json').read_text())['snapshot'];m=json.loads((P/'manifest.json').read_text());n=m['resolution'];bs=json.loads((ROOT/'resources/biomes.json').read_text());assert len(m['islands'])==16 and len({b['id'] for b in bs})==20;assert len({i['id'] for i in m['islands']})==16;assert m['world_size']==24000
# Same topology as terrain_lod.gd, check every border vertex, exact coverage and nondegenerate triangles.
def topo(n,l):
 step=1<<l;w=n+1;s=[];lookup={};t=[]
 for z in range(w):
  for x in range(w):
   if x in (0,n) or z in (0,n) or x%step==0 and z%step==0:lookup[z*w+x]=len(s);s.append((x,z))
 def tri(a,b,c):t.append((lookup[a],lookup[b],lookup[c]))
 for z in range(step,n-step,step):
  for x in range(step,n-step,step):
   a=z*w+x;b=a+step*w;tri(a,a+step,b);tri(b,a+step,b+step)
 for side in range(4):
  o=[0,n,n*w+n,n*w][side];a=[1,w,-1,-w][side];inn=[w,-1,-w,1][side];inner=o+step*inn
  for x in range(n):
   at=o+x*a;anchor=max(step,min(n-step,x-x%step));tri(at,at+a,inner+anchor*a)
  for x in range(step,n-step,step):
   at=inner+x*a;tri(at,o+(x+step)*a,at+step*a)
 return np.array(s),np.array(t)
layouts=[topo(n,l) for l in range(4)];edges=[]
for l,(s,t) in enumerate(layouts):
 a=s[t];cross=(a[:,1,0]-a[:,0,0])*(a[:,2,1]-a[:,0,1])-(a[:,1,1]-a[:,0,1])*(a[:,2,0]-a[:,0,0]);assert (cross>0).all() and cross.sum()==2*n*n;edge=set(map(tuple,s[(s[:,0]==0)|(s[:,0]==n)|(s[:,1]==0)|(s[:,1]==n)]));assert len(edge)==4*n;edges.append(edge)
assert all(e==edges[0] for e in edges)
print('PASS: 4 LODs, contorno idêntico e cobertura de 100% da célula.')
areas=[];boxes=[];total=0;volumes=0;waters=0;land=0;minarea=1e99;maxpeak=0;allhash=[]
for d in m['islands']:
 p=np.fromfile(P/d['id']/'top.bin',dtype='<f4').reshape(d['rows'],d['cols'],3);sky=d['altitude']>0;bottom=np.fromfile(P/d['id']/'bottom.bin',dtype='<f4').reshape(p.shape) if sky else None
 assert np.isfinite(p).all() and abs(np.ptp(p[:,:,0])-d['width'])<.01 and abs(np.ptp(p[:,:,2])-d['depth'])<.01;assert p[:,:,1].max()<=d['peak']+.01;assert p[:,:,1].max()>=d['peak']*.90;assert abs(d['x'])+d['width']/2<=12000 and abs(d['z'])+d['depth']/2<=12000
 if sky:
  assert np.isfinite(bottom).all() and np.all(p[1:-1,1:-1,1]>bottom[1:-1,1:-1,1]);assert np.array_equal(p[[0,-1]],bottom[[0,-1]]) and np.array_equal(p[:,[0,-1]],bottom[:,[0,-1]]);volumes+=1
 else:
  assert np.all(p[[0,-1],:,1]==-400) and np.all(p[:,[0,-1],1]==-400);assert ndimage.label(p[:,:,1]>0)[1]==1;land+=1
 for q in boxes:
  assert abs(q['x']-d['x'])>=(q['width']+d['width'])/2 or abs(q['z']-d['z'])>=(q['depth']+d['depth'])/2,(q['id'],d['id'])
 boxes.append(d);total+=d['nx']*d['nz'];maxpeak=max(maxpeak,p[:,:,1].max())
 for a in d['waters']:
  if a['kind']=='river':assert np.all(np.diff(np.array(a['points'])[:,1])<=1e-8)
  waters+=1
 # All triangles on every chunk and all four LODs, including underside. Adjacent chunks share global raster indices.
 for tz in range(d['nz']):
  for tx in range(d['nx']):
   for s,t in layouts:
    x,z=s.T
    for f in [p,bottom] if sky else [p]:
     a=f[tz*n+z,tx*n+x][t];ar=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1);minarea=min(minarea,float(ar.min()));assert ar.min()>1e-7,(d['id'],tx,tz,ar.min())
 # Reproduce original config using the exact generator, independently of on-disk data.
 cfg=json.loads((ROOT/'resources/world.json').read_text());source=next(i for i in cfg['islands'] if i['id']==d['id']);_,again,b2,_=gen(source,cfg);assert np.array_equal(p,again);assert not sky or np.array_equal(bottom,b2)
 print('PASS:',d['id'],d['nx']*d['nz'],'chunks; peak',round(float(p[:,:,1].max()),2),'m')
print(f'PASS: {land} marítimas + {volumes} celestes, {total} chunks, {waters} elementos hídricos, pico {maxpeak:.1f} m, menor área dupla {minarea:.5f} m²; determinismo integral.')
print('PENDENTE: Godot, raycasts, corpo físico, FPS, renderização, LOD e streaming em tempo real.')
