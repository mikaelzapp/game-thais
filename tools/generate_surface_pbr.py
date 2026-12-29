"""Deterministic original stylized PBR tiles; periodic fields, no external assets."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
from generate_textures import PALETTES, SIZE, norm, noise, cell_field, rgb
ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'assets/terrain/textures'
# More restrained natural palettes. Height information is independent of lighting.
PARAMS={
 'grass':('#344727','#718049',.92,.48), 'dirt':('#5a4533','#9a7854',.91,.50),
 'sand':('#ac9876','#d2c4a4',.88,.24), 'rock':('#52565a','#a2a39b',.84,.78),
 'purple_rock':('#50445c','#927e9c',.78,.66), 'basalt':('#333739','#727675',.89,.85),
 'ash':('#4a4441','#8b8074',.95,.30), 'snow':('#c5d0d3','#f0eee6',.89,.22),
 'ice':('#7095aa','#bcd1d7',.42,.28), 'mud':('#403a2c','#77654b',.66,.44),
 'crystal':('#53798f','#a1c8cf',.43,.70), 'corrupted':('#453843','#805c72',.86,.64),
 'moss':('#34452b','#758451',.94,.52), 'tropical':('#3c5a2b','#8b9950',.92,.50)}

def build(name, i):
    lo,hi,rough,strength=PARAMS[name];kind=PALETTES[name][2]
    rng=np.random.default_rng(60713+977*i);large=noise(rng,25);medium=noise(rng,7);fine=noise(rng,1.3);micro=noise(rng,.52)
    y,x=np.mgrid[0:SIZE,0:SIZE]/SIZE*2*np.pi
    _,cells=cell_field(rng,15 if kind=='stone' else 19)
    if kind=='grass':
        # Dense directional blades on patches of soil, not broad noisy blobs.
        blades=np.clip((noise(rng,.6)-.53)*2.3,0,1)
        blades=np.maximum(blades,np.roll(blades,1,0)*.82); blades=np.maximum(blades,np.roll(blades,2,0)*.6)
        h=.26*medium+.21*fine+.12*micro+.41*blades
        v=.36*large+.26*medium+.18*fine+.20*blades
    elif kind=='stone':
        strata=norm(gaussian_filter(rng.random((SIZE,SIZE)),(3,22),mode='wrap'))
        bands=.5+.5*np.sin(7*y+2.8*np.sin(2*x)+5*large+1.1*medium)
        fracture=(1-cells)**2*(.22+.78*medium)
        h=.31*strata+.24*medium+.21*bands+.17*fine-.07*fracture
        v=.34*large+.24*strata+.17*medium+.16*bands+.09*fine-.055*fracture
    elif kind=='crystal':
        veins=np.exp(-9*np.abs(np.sin(5*x+3*y+6*large+1.6*medium)))
        flow=norm(gaussian_filter(rng.random((SIZE,SIZE)),(13,2.5),mode='wrap'))
        facet=.16 if name=='crystal' else .06
        h=.29*flow+.26*medium+.16*fine+.17*veins+facet*cells
        v=.39*large+.24*flow+.17*medium+.1*fine+.10*veins+facet*.4*cells
    elif kind=='sand':
        ripples=.5+.5*np.sin(29*y+4*np.sin(3*x)+1.3*medium)
        h=.24*medium+.22*fine+.22*micro+.32*ripples
        v=.44*large+.23*medium+.16*fine+.10*micro+.07*ripples
    elif kind=='dirt':
        grit=np.clip((fine-.55)*2,0,1);h=.32*medium+.34*fine+.18*micro+.16*cells
        v=.38*large+.30*medium+.22*fine+.10*grit
    else:
        h=.42*medium+.36*fine+.22*micro;v=.49*large+.30*medium+.16*fine+.05*micro
    v=np.clip((v-.5)*1.45+.5,0,1)
    color=rgb(lo)[None,None,:]*(1-v[:,:,None])+rgb(hi)[None,None,:]*v[:,:,None]
    # Tiny chromatic variation, independent of the normal/height field.
    color*=1+(medium[:,:,None]-.5)*np.array([.07,.025,-.045])
    # Central periodic derivatives of the height field. Packed RGB: tangent X, Y, roughness.
    h=gaussian_filter(h,.6,mode='wrap')
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*strength*2.6
    gy=(np.roll(h,-1,0)-np.roll(h,1,0))*strength*2.6
    inv=1/np.sqrt(1+gx*gx+gy*gy);nx=-gx*inv;ny=-gy*inv
    r=np.clip(rough+(medium-.5)*.19+(fine-.5)*.07,.24,.99)
    pack=np.stack([nx*.5+.5,ny*.5+.5,r],-1)
    normal=np.stack([nx*.5+.5,ny*.5+.5,inv*.5+.5],-1)
    def write(path,array):Image.fromarray(np.uint8(np.round(np.clip(array,0,1)*255))).save(path,optimize=True)
    write(DEST/f'{name}.png',color);write(DEST/f'{name}_nr.png',pack)
    # Separate normal/roughness maps are useful for editing/export, runtime loads only packed map.
    write(DEST/f'{name}_normal.png',normal);write(DEST/f'{name}_roughness.png',r)

if __name__=='__main__':
    DEST.mkdir(parents=True,exist_ok=True)
    for i,name in enumerate(PARAMS):build(name,i)
    print(f'{len(PARAMS)} albedos, normal maps, roughness maps, packed NR maps ({SIZE}x{SIZE})')
