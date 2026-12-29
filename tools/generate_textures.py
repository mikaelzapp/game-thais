"""Original, deterministic, seamless stylized material tiles; no external assets."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]; DEST=ROOT/'assets'/'terrain'/'textures'; SIZE=512
PALETTES={
 'grass':('#334b2d','#83934e','grass'), 'dirt':('#48362b','#9e7850','dirt'),
 'sand':('#9e8763','#d5c5a0','sand'), 'rock':('#41464a','#9da3a3','stone'),
 'purple_rock':('#3d344a','#8d769f','crystal'), 'basalt':('#242a2d','#727579','stone'),
 'ash':('#353335','#83796f','dust'), 'snow':('#aabcc4','#f3f3eb','dust'),
 'ice':('#537f9b','#bcd9e1','crystal'), 'mud':('#302e26','#77694a','dirt'),
 'crystal':('#3b617a','#90c4d3','crystal'), 'corrupted':('#322a35','#77566d','crystal'),
 'moss':('#354838','#758965','grass'), 'tropical':('#2d5330','#7d9b4f','grass'),
 'fresh_water':('#214b57','#668c91','water'), 'ocean_water':('#153e55','#447b87','water'),
 'lava':('#481c1a','#d56b27','lava')}
def rgb(s):return np.array([int(s[i:i+2],16) for i in (1,3,5)],float)/255

def norm(a):
    lo,hi=np.percentile(a,[2,98]);return np.clip((a-lo)/max(hi-lo,1e-9),0,1)
def noise(rng,s):return norm(gaussian_filter(rng.random((SIZE,SIZE)),s,mode='wrap'))
def cell_field(rng,grid=13):
    # Periodic Voronoi ridges using nearest and second-nearest distances.
    yy,xx=np.mgrid[0:SIZE,0:SIZE]; cell=SIZE/grid; ix=(xx/cell).astype(int);iy=(yy/cell).astype(int)
    jx=rng.uniform(.16,.84,(grid,grid));jy=rng.uniform(.16,.84,(grid,grid));d1=np.full(xx.shape,np.inf);d2=d1.copy()
    for dy in (-1,0,1):
        for dx in (-1,0,1):
            i=ix+dx;j=iy+dy;d=((xx/cell-i-jx[j%grid,i%grid])**2+(yy/cell-j-jy[j%grid,i%grid])**2)**.5
            d2=np.minimum(d2,np.maximum(d,d1));d1=np.minimum(d1,d)
    return d1,np.clip((d2-d1)*4,0,1)
def generate(name,lo,hi,kind,seed):
    rng=np.random.default_rng(seed);large=noise(rng,19);mid=noise(rng,4.2);fine=noise(rng,.8);grain=rng.random((SIZE,SIZE));y,x=np.mgrid[0:SIZE,0:SIZE]/SIZE*2*np.pi
    v=.36*large+.34*mid+.2*fine+.1*grain
    if kind=='grass':
        blades=np.clip((noise(rng,.65)-.58)*3,0,1);v=.43*large+.22*mid+.20*fine+.15*blades
    elif kind=='sand':v=.35*large+.22*fine+.15*grain+.28*(.5+.5*np.sin(19*y+4*np.sin(3*x)+2*mid))
    elif kind=='stone':
        _,edge=cell_field(rng,12);v=.33*large+.25*mid+.18*fine+.24*edge
    elif kind=='crystal':
        _,edge=cell_field(rng,10);vein=np.exp(-7*np.abs(np.sin(5*x+3*y+3*large)));v=.36*large+.23*mid+.16*fine+.25*vein;v*=.76+.24*edge
    elif kind=='water':v=.45*large+.35*mid+.2*(.5+.5*np.sin(8*x+13*y+3*mid))
    elif kind=='lava':
        _,edge=cell_field(rng,9);v=.25*large+.15*mid+.60*(1-edge)**2
    elif kind=='dust':v=.50*large+.25*mid+.18*fine+.07*grain
    v=np.clip(v,0,1);color=rgb(lo)[None,None,:]*(1-v[:,:,None])+rgb(hi)[None,None,:]*v[:,:,None];color=np.uint8(np.round(np.clip(color,0,1)*255));Image.fromarray(color).save(DEST/f'{name}.png',optimize=True)
if __name__=='__main__':
    DEST.mkdir(parents=True,exist_ok=True)
    for i,(name,(lo,hi,kind)) in enumerate(PALETTES.items()):generate(name,lo,hi,kind,38117+i*977)
