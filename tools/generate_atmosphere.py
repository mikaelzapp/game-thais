"""Generate a seamless cloud-density texture for the sky and celestial mist. No network."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'assets/atmosphere'; OUT.mkdir(exist_ok=True)
SIZE=512
rng=np.random.default_rng(133701)
def noise(n):
 a=rng.random((n,n)); a=np.pad(a,((0,1),(0,1)),mode='wrap'); a=zoom(a,SIZE/n,order=3,mode='wrap',grid_mode=True)[:SIZE,:SIZE]
 # Explicitly periodic FFT smoothing for a seamless texture.
 return (a-a.min())/(a.max()-a.min())
# FFT-periodic spectral noise, multiple scales and distinct anisotropy.
def field(sigx,sigy):
 a=gaussian_filter(rng.standard_normal((SIZE,SIZE)),(sigy,sigx),mode='wrap');return (a-a.mean())/max(a.std(),1e-8)
a=.53*field(29,21)+.26*field(11,8)+.13*field(4,3)+.08*field(1.4,1.1)
a=np.clip(.5+a*.22,0,1)
Image.fromarray(np.uint8(np.round(a*255))).save(OUT/'cloud_field.png',optimize=True)
print('cloud_field.png: 512 x 512, periodic noise, seed 133701')
