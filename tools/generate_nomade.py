"""Deterministic original assets. No third-party art. Only writes assets/nomade."""
from pathlib import Path
import json, math
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import map_coordinates, gaussian_filter, distance_transform_edt
from scipy.interpolate import RegularGridInterpolator
P=Path(__file__).resolve().parents[1]; OUT=P/'assets/nomade'; T=OUT/'textures'; M=OUT/'models'; T.mkdir(parents=True,exist_ok=True); M.mkdir(exist_ok=True)
import sys
N=1024; Y,X=np.mgrid[0:N,0:N].astype(np.float32)/N; rng=np.random.default_rng(12001)
def noise(k,s):return map_coordinates(np.random.default_rng(s).random((k,k),dtype=np.float32),[Y*k,X*k],order=3,mode='grid-wrap')
def norm(v):return np.clip((v-np.percentile(v,2))/(np.percentile(v,98)-np.percentile(v,2)+1e-6),0,1)
def fb(s):return norm(sum(noise(k,s+i)*w for i,(k,w) in enumerate([(5,.34),(13,.27),(37,.19),(103,.12),(260,.08)])))
def image(a,p):Image.fromarray(np.uint8(np.clip(a,0,1)*255+.5)).save(p,compress_level=3)
def col(h):return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)/255
if "--models-only" not in sys.argv:
 pts=np.ones((N,N),bool)
 for i in range(1800):
  x,y=rng.integers(0,N,2);pts[y,x]=False
 D=distance_transform_edt(np.tile(pts,(3,3)))[N:2*N,N:2*N].astype(np.float32); peb=np.exp(-(D/4.2)**2)*(.35+.65*noise(30,12)); grain=rng.random((N,N),dtype=np.float32)
 def motif(kind,seed):
  r=np.random.default_rng(seed); im=Image.new('L',(N,N)); d=ImageDraw.Draw(im)
  for i in range({'root':48,'leaf':440,'grass':6500,'bark':100}[kind]):
   x,y=r.uniform(0,N,2); a=r.uniform(0,6.28) if kind!='bark' else np.pi/2+r.normal(0,.08); l=r.uniform(60,190) if kind=='root' else r.uniform(8,24) if kind=='leaf' else r.uniform(3,15) if kind=='grass' else r.uniform(70,310); w=r.uniform(2,7) if kind!='grass' else 1; dr=np.array([np.cos(a),np.sin(a)]); side=np.array([-dr[1],dr[0]]); val=int(r.integers(100,245))
   for ox in (-N,0,N):
    for oy in (-N,0,N):
     p=np.array([x+ox,y+oy]); q=p+dr*l; mid=(p+q)/2+side*l*.12
     if kind=='leaf':d.polygon([tuple(p),tuple(mid+side*w),tuple(q),tuple(mid-side*w)],fill=val)
     else:d.line([tuple(p),tuple(mid),tuple(q)],fill=val,width=max(1,int(w)))
  return gaussian_filter(np.array(im,dtype=np.float32)/255,.65,mode='wrap')
 roots,leaves,fibers,bark=[motif(k,88+i) for i,k in enumerate(('root','leaf','grass','bark'))]
 spec=[('dry','705943','a28b67',.86,'soil'),('wet','413a2c','746451',.59,'soil'),('forest','302c20','65563b',.91,'leaf'),('grass','40582b','87974a',.91,'grass'),('moss','394c25','74874a',.94,'grass'),('roots','493724','907252',.86,'root'),('pebbles','655c4d','a79a80',.83,'stone'),('litter','493521','a67e47',.93,'leaf'),('sand_dry','a08b67','dbcca3',.90,'sand'),('sand_wet','70644d','b3a281',.64,'sand'),('rock','4b514d','96968b',.87,'rock'),('moss_rock','424d35','87916b',.90,'rock'),('mud','3c3629','796c52',.61,'soil'),('bark','3c2d21','8b7155',.88,'bark')]
 for i,(name,lo,hi,rough,kind) in enumerate(spec):
  f=fb(100+i*23); fine=noise(190,500+i); structure={'grass':fibers*.65+peb*.12,'leaf':leaves*.67+roots*.16+peb*.13,'root':roots*.82+peb*.13,'stone':peb*.85,'soil':peb*.18+grain*.06,'bark':bark*.70+norm(abs(np.sin(2*np.pi*(X*31+noise(11,124)*1.8))))*.23,'rock':norm(abs(np.sin(2*np.pi*(X*8+Y*3+noise(8,121+i)*.65))))*.33+peb*.18,'sand':(np.sin(2*np.pi*(X*13+Y*17+noise(9,121)*1.4))*.5+.5)*.11+peb*.06}[kind]
  h=norm(f*.45+fine*.15+structure*.55+grain*.04); v=np.clip(.22+.49*f+.12*fine+.23*structure+.08*(grain-.5),0,1); rgb=col(lo)*(1-v[:,:,None])+col(hi)*v[:,:,None]; ao=np.clip(.69+.31*h-.14*np.maximum(gaussian_filter(h,3,mode='wrap')-h,0),.55,1);rgb*=ao[:,:,None]**.65
  if kind in ('leaf','root'):rgb=rgb*(1-structure[:,:,None]*.22)+col('a07942')*structure[:,:,None]*.22
  if kind=='grass':rgb=rgb*(1-fibers[:,:,None]*.19)+col('9baa5e')*fibers[:,:,None]*.19
  dx=(np.roll(h,-1,1)-np.roll(h,1,1))*.72;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*.72; nz=np.sqrt(1+dx*dx+dy*dy);r=np.clip(rough+(fine-.5)*.12-(h-.5)*.14,.35,.98)
  image(np.dstack([rgb,h]),T/f'{name}_ah.png');image(np.dstack([.5+.5*dx/nz,.5+.5*dy/nz,r,ao]),T/f'{name}_nra.png');print('texture',name,flush=True)
 for sp in ('pine','oak'):
  r=np.random.default_rng(13001 if sp=='pine' else 13002); im=Image.new('RGBA',(512,512),(45,69,36,0));d=ImageDraw.Draw(im)
  for j in range(17):
   t=.08+j*.049;a=np.array([256,480-420*t]);sign=(-1)**j;end=a+np.array([sign*(1-t*.76)*r.uniform(115,205),-r.uniform(35,90)]);d.line([tuple(a),tuple(end)],fill=(100,76,45,255),width=max(2,int(7*(1-t))))
   for k in range(16 if sp=='pine' else 8):
    q=a+(end-a)*(k+1)/(17 if sp=='pine' else 9)
    for s in (-1,1):
     v=q+np.array([sign*r.uniform(8,25),s*r.uniform(12,34)-7]);g=int(r.integers(83,145))
     if sp=='pine':d.line([tuple(q),tuple(v)],fill=(int(g*.61),g,int(g*.49),255),width=int(r.integers(2,5)))
     else:
      a1=r.uniform(-1.4,1.4);axis=np.array([np.sin(a1),-np.cos(a1)]);side=np.array([-axis[1],axis[0]]);l=r.uniform(19,35);poly=[]
      for s1 in np.linspace(0,1,13):poly.append(tuple(v+axis*l*s1+side*l*.30*np.sin(np.pi*s1)*(1+.22*np.sin(s1*7*np.pi))))
      for s1 in np.linspace(1,0,13):poly.append(tuple(v+axis*l*s1-side*l*.30*np.sin(np.pi*s1)*(1+.22*np.sin(s1*7*np.pi))))
      d.polygon(poly,fill=(int(g*.69),g,int(g*.43),255));d.line([tuple(q),tuple(v),tuple(v+axis*l*.8)],fill=(int(g*.8),int(g*.87),int(g*.47),255),width=1)
  d.line([(256,480),(256,42)],fill=(100,83,52,255),width=5);im.save(T/f'{sp}_foliage.png')
 base=P/'generated/snapshots/v001'; manifest=json.loads((base/'manifest.json').read_text()); island=next(x for x in manifest['islands'] if x['id']=='nomade'); orig=P/'generated/vegetation/v001/nomade'; idx=json.loads((orig/'index.json').read_text())['index']; rec=np.fromfile(orig/'instances.bin','<f4').reshape(-1,7)
 S=512;yy,xx=np.mgrid[0:S,0:S];xx=xx/(S-1)*600-300;yy=yy/(S-1)*500-250;forest=np.zeros((S,S),np.float32);rocks=np.zeros_like(forest);clear=np.zeros_like(forest)
 for key,entries in idx.items():
  if '_0_' not in key:continue
  for sp in ('pine','oak','rock'):
   if sp not in entries:continue
   off,c=entries[sp]
   for x,y,z,rot,scale,nx,nz in rec[off:off+c]:
    r=1.4*scale if sp=='rock' else 8*scale;dist=(xx-x)**2+(yy-z)**2
    if sp=='rock':rocks=np.maximum(rocks,np.exp(-dist/(r*r)))
    else:forest+=np.exp(-dist/(r*r*2))*.42
 for mark in island['markers']:
  d=np.sqrt((xx-mark['x'])**2+(yy-mark['z'])**2);clear=np.maximum(clear,np.clip((mark['radius']+8-d)/8,0,1))
 top=np.fromfile(base/'nomade/top.bin','<f4').reshape(island['rows'],island['cols'],3);wet=np.fromfile(P/'generated/hydrology/v001/nomade/wetness.bin',np.uint8).reshape(top.shape[:2])/255
 inter=RegularGridInterpolator((top[:,0,2],top[0,:,0]),wet,bounds_error=False,fill_value=0);moist=inter(np.stack([yy,xx],axis=-1));image(np.dstack([np.clip(forest,0,1),clear,moist,rocks]),T/'ecology.png')
else:
 spec=[(x,) for x in ["dry","wet","forest","grass","moss","roots","pebbles","litter","sand_dry","sand_wet","rock","moss_rock","mud","bark"]]
# Mesh record: xyz, normal xyz, uv, rgb, part. Part 0 wood, 1 foliage, 2 grass, 3 litter.
def unit(v):return v/max(np.linalg.norm(v),1e-9)
def direction(a):return np.array([np.cos(a),0,np.sin(a)])
class Mesh:
 def __init__(self):self.data=[]
 def tri(self,a,b,c,color,part,uv=((0,0),(1,0),(0,1)),ns=None):
  a,b,c=map(np.asarray,(a,b,c));n=unit(np.cross(c-a,b-a))
  if np.linalg.norm(n)<.5:return
  for i,p in enumerate([a,b,c]):self.data.append([*p,*(n if ns is None else ns[i]),*uv[i],*np.clip(color,0,1),part])
 def tube(self,points,radii,sides,color):
  rings=[];normals=[]
  for i,p in enumerate(points):
   axis=unit(np.asarray(points[min(i+1,len(points)-1)])-points[max(0,i-1)]);ref=np.array([0,0,1]) if abs(axis[2])<.8 else np.array([1,0,0]);a=unit(np.cross(axis,ref));b=unit(np.cross(axis,a));ring=[];ns=[]
   for k in range(sides):
    n=a*np.cos(k*2*np.pi/sides)+b*np.sin(k*2*np.pi/sides);ring.append(p+n*radii[i]*(1+.065*np.sin(k*5+i)));ns.append(n)
   rings.append(ring);normals.append(ns)
  for i in range(len(rings)-1):
   for j in range(sides):
    k=(j+1)%sides;a,b,c,d=rings[i][j],rings[i][k],rings[i+1][j],rings[i+1][k];na,nb,nc,nd=normals[i][j],normals[i][k],normals[i+1][j],normals[i+1][k];self.tri(a,c,b,color,0,ns=[na,nc,nb]);self.tri(b,c,d,color,0,ns=[nb,nc,nd])
 def card(self,p,d,side,l,w,color):
  a=p-side*w*.5;b=p+side*w*.5;c=p+d*l-side*w*.5;e=p+d*l+side*w*.5;self.tri(a,c,b,color,1,[(0,1),(0,0),(1,1)]);self.tri(b,c,e,color,1,[(1,1),(0,0),(1,0)])
 def blade(self,root,d,h,w,bend,color,segments):
  side=unit(np.cross(d,[0,1,0]));last=None
  for t in np.linspace(0,1,segments+1):
   p=root+[0,h*t,0]+d*h*bend*t*t;rad=w*.5*(1-t)**.65;pair=(p-side*rad,p+side*rad)
   if last is not None:
    a,b=last;c,e=pair;self.tri(a,c,b,color,2,[(0,pt),(0,t),(1,pt)],ns=[np.array([0,1,0])]*3)
    if rad>0:self.tri(b,c,e,color,2,[(1,pt),(0,t),(1,t)],ns=[np.array([0,1,0])]*3)
   last=pair;pt=t
 def save(self,name):
  a=np.array(self.data,dtype='<f4');assert a.shape[1]==12 and len(a)%3==0 and np.isfinite(a).all();a.tofile(M/f'{name}.bin');return len(a)//3
counts={}
for sp in ('pine','oak'):
 for v in range(4):
  for lod in range(3):
   r=np.random.default_rng(12001+v*100+(0 if sp=='pine' else 1000));m=Mesh();h=(10.5+v*.8) if sp=='pine' else (7.5+v*.65);radius=(.24+v*.025) if sp=='pine' else (.34+v*.04);lean=direction(r.uniform(0,6.28))*r.uniform(.12,.65);ts=np.linspace(-.015,1,[8,5,4][lod]);pts=[lean*t*t+[0,h*t,0] for t in ts];rads=[radius*max(.075,(1-max(t,0))**.85) for t in ts];m.tube(pts,rads,[10,7,5][lod],col('a9977c'))
   if lod<2:
    for j in range(5 if lod==0 else 3):
     d=direction(j*2.4+v);m.tube([np.array([0,.22,0]),d*.27+[0,.07,0],d*(.6+radius)+[0,-1.05,0]],[radius*.50,radius*.30,.015],5 if lod==0 else 4,col('82775d'))
   nb=22 if sp=='pine' else 13
   for j in range(nb):
    t=(.21+j/(nb-1)*.72) if sp=='pine' else (.39+j/(nb-1)*.45);angle=j*2.39996+r.uniform(-.28,.28)+v;d=direction(angle);reach=(2.85*(1-t)**.58 if sp=='pine' else 2.6*(.65+.35*np.sin(t*3)))*r.uniform(.75,1.2);p=lean*t*t+[0,h*t,0];mid=p+d*reach*.52+[0,-.14 if sp=='pine' else .48,0];tip=p+d*reach+[0,.12 if sp=='pine' else 1.1,0]
    if j%[1,2,3][lod]:continue
    m.tube([p,mid,tip],[radius*(.35 if sp=='pine' else .52),radius*.16,.012],[6,5,4][lod],col('9d896b'))
    for k in range([4,2,1][lod]):
     f=(k+.9)/([4,2,1][lod]+.5);q=p+(tip-p)*f;sd=direction(angle+(-1 if k%2 else 1)*r.uniform(.52,1.3));end=q+sd*(reach*.52)+[0,.22 if sp=='pine' else .55,0]
     if lod==0:m.tube([q,end],[radius*.12,.008],4,col('8b785d'))
     for l in range([3,2,2][lod]):
      a=q+(end-q)*(l+.3)/[3,2,2][lod];axis=unit(end-q+[0,.38 if sp=='pine' else .6,0]);side=unit(np.cross(axis,[0,1,0]))
      for plane in range(2 if lod<2 else 1):m.card(a,axis,side if plane==0 else unit(np.cross(axis,side)),(1.1 if sp=='pine' else 1.65)*(1+.18*lod),(.95 if sp=='pine' else 1.5)*(1+.23*lod),np.ones(3)*r.uniform(.84,1.03))
   for j in range(4):m.card(lean+[0,h*.86,0],unit(direction(j*1.57)*.4+[0,1,0]),direction(j*1.57+1.57),h*.17,.75 if sp=='pine' else 1.6,np.ones(3))
   counts[f'{sp}_{v}_{lod}']=m.save(f'{sp}_{v}_{lod}')
for v in range(8):
 for lod in range(3):
  r=np.random.default_rng(15001+v);m=Mesh();height=[.075,.095,.12,.18,.22,.26,.37,.48][v];spread=[.055,.065,.075,.10,.11,.13,.14,.17][v]
  for j in range([9,5,3][lod]):
   d=direction(r.uniform(0,6.28));root=direction(r.uniform(0,6.28))*r.uniform(0,spread);h=height*r.uniform(.75,1.0);w=r.uniform(.006,.019)*(1.2 if v>=3 else 1);m.blade(root,d,h,w,r.uniform(.15,.65),col('a9b37b') if v!=7 else col('b1ad6b'),[3,2,1][lod])
  counts[f'grass_{v}_{lod}']=m.save(f'grass_{v}_{lod}')
for v in range(3):
 m=Mesh();r=np.random.default_rng(16001+v)
 if v==0:
  for j in range(6):
   d=direction(r.uniform(0,6.28));a=direction(r.uniform(0,6.28))*r.uniform(.01,.13)+[0,.014,0];b=a+d*.065;side=direction(np.arctan2(d[2],d[0])+np.pi/2)*.022;c=(a+b)/2+[0,.006,0];m.tri(a,c+side,b,col('9d703c'),3);m.tri(a,b,c-side,col('7a552d'),3)
 elif v==1:m.tube([np.array([-.13,.018,0]),np.array([0,.025,.03]),np.array([.14,.018,.02])],[.012,.01,.004],5,col('9d805b'))
 else:
  for j in range(5):
   a=np.array([0,.012+j*.014,0]);b=a+[0,.016,0];m.tube([a,b],[.026*(1-j*.12),.009],6,col('a3895b'))
 counts[f'detail_{v}']=m.save(f'detail_{v}')
# Uneven, smooth-normal stones, with flattened buried base; small radius matches old records.
for v in range(3):
 for lod in range(2):
  m=Mesh();r=np.random.default_rng(18001+v);segs,stacks=(14,9) if lod==0 else (8,5);rings=[];norms=[]
  scale=np.array([.52+r.uniform(0,.16),.36+r.uniform(0,.12),.40+r.uniform(0,.15)])
  for j in range(stacks+1):
   th=np.pi*j/stacks;ring=[];nr=[]
   for k in range(segs):
    phi=k*2*np.pi/segs;n=np.array([np.sin(th)*np.cos(phi),np.cos(th),np.sin(th)*np.sin(phi)]);ir=1+.13*np.sin(phi*3+v)*np.sin(th)**2+.09*np.cos(phi*5-th*3+v)*np.sin(th);q=n*scale*ir+[0,.12,0];ring.append(q);nr.append(unit(n/scale))
   rings.append(ring);norms.append(nr)
  for j in range(stacks):
   for k in range(segs):
    n=(k+1)%segs;a,b,c,d=rings[j][k],rings[j][n],rings[j+1][k],rings[j+1][n];na,nb,nc,nd=norms[j][k],norms[j][n],norms[j+1][k],norms[j+1][n]
    color=col('d9d8cd')
    m.tri(a,c,b,color,4,ns=[na,nc,nb]);m.tri(b,c,d,color,4,ns=[nb,nc,nd])
  counts[f'rock_{v}_{lod}']=m.save(f'rock_{v}_{lod}')
(OUT/'manifest.json').write_text(json.dumps({'seed':12001,'terrain_layers':[s[0] for s in spec[:-1]],'resolution':N,'mesh_triangles':counts,'vertex_stride':12,'source':'original procedural; no third-party art'},indent=2));print('models',len(counts),'triangles',sum(counts.values()))
