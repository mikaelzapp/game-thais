"""Read-only height, slope and shore queries shared by island-local bakes."""
import hashlib
import json
import zlib
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from refine_hydrology import topo

ROOT=Path(__file__).resolve().parents[1]
CONF=ROOT/'resources/nomade/reborn'
OUT=ROOT/'assets/nomade/reborn'
SOURCE=ROOT/'generated/snapshots/v001/nomade'
WATER=ROOT/'generated/hydrology/v001/nomade'
FLORA=ROOT/'generated/vegetation/v001/nomade'
R=np.random.default_rng(1200107)
X,Z=600,500
raw=np.fromfile(SOURCE/'top.bin','<f4').reshape(65,97,3)
wet=np.fromfile(SOURCE/'wet.bin','u1').reshape(65,97)
world=json.loads((SOURCE.parent/'manifest.json').read_text(encoding='utf8'))
island=next(i for i in world['islands'] if i['id']=='nomade')
assert island['seed']==12001 and world['resolution']==32 and island['width']==X and island['depth']==Z
bank=json.loads((CONF/'manifest_017.json').read_text())['assets']
base={a['id']:a for a in json.loads((CONF.parent/'allowed_assets.json').read_text())['assets']}
def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def smooth(a,b,v):
    t=np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)


def noise(k):
    v=gaussian_filter(R.standard_normal((Z,X)),k)
    return v/v.std()


def sample(field,x,z):
    return map_coordinates(field,[z+249.5,x+299.5],order=1,mode='nearest')


def triangles():
    samples,indices=topo(32,0)
    q=samples[indices]
    for iz in range(2):
        for ix in range(3):
            c=q+[ix*32,iz*32]
            tx,tz=c[:,:,0],c[:,:,1]
            yield raw[tz,tx].astype(float)


def terrain(x,z):
    # Match the diagonal of every LOD0 cell, including each chunk's edge fans.
    gx=(x+300)/6.25
    gz=(z+250)/7.8125
    ix=np.clip(np.floor(gx).astype(int),0,95)
    iz=np.clip(np.floor(gz).astype(int),0,63)
    u,v=gx-ix,gz-iz
    flip=flips[iz,ix]
    u=np.where(flip,1-u,u)
    left=ix+flip
    right=ix+1-flip
    h=raw[:,:,1]
    a,b,c,d=h[iz,left],h[iz,right],h[iz+1,left],h[iz+1,right]
    top=u+v<=1
    y=np.where(top,a+u*(b-a)+v*(c-a),d+(1-u)*(c-d)+(1-v)*(b-d))
    sx=np.where(top,b-a,d-c)/6.25*np.where(flip,-1.,1.)
    sz=np.where(top,c-a,d-b)/7.8125
    return y,sx,sz


flips=np.zeros((64,96),int)
for mesh in triangles():
    lo=mesh.min(1)
    assert (np.ptp(mesh[:,:,0],axis=1)<=6.251).all()
    corner=((mesh[:,:,0]==lo[:,0,None]) & (mesh[:,:,2]==lo[:,2,None])).any(1)
    ix=np.rint((lo[:,0]+300)/6.25).astype(int)
    iz=np.rint((lo[:,2]+250)/7.8125).astype(int)
    flips[iz[~corner],ix[~corner]]=0
    high=mesh.max(1)
    opposite=((mesh[:,:,0]==high[:,0,None]) & (mesh[:,:,2]==high[:,2,None])).any(1)
    flips[iz[corner & opposite],ix[corner & opposite]]=1
for mesh in triangles():
    p=mesh.mean(1)
    assert np.max(abs(terrain(p[:,0],p[:,2])[0]-p[:,1]))<.0002

# Exact footprint of the fresh water triangles at 25 cm resolution, plus a dry safety margin.
water=np.fromfile(WATER/'water.bin','<f4').reshape(-1,3)
water_idx=json.loads((WATER/'index.json').read_text())['index']
mask=Image.new('L',(X*4,Z*4))
draw=ImageDraw.Draw(mask)
for key,groups in water_idx.items():
    if not key.endswith('_0'):continue
    start,count=groups['fresh']
    for tri in water[start:start+count].reshape(-1,3,3):
        draw.polygon([((x+300)*4,(z+250)*4) for x,y,z in tri],fill=1)
shore=distance_transform_edt(np.asarray(mask)==0)[2::4,2::4]/4
zz,xx=np.mgrid[:Z,:X].astype(float)
zz-=249.5
xx-=299.5
yy,sx,sz=terrain(xx,zz)
reserved=np.full_like(xx,1e3)
for m in island['markers']:
    reserved=np.minimum(reserved,np.hypot(xx-m['x'],zz-m['z'])-m['radius'])
