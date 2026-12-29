"""Deterministic, seamless 2m-square grass detail texture. No external assets."""
from pathlib import Path
from PIL import Image, ImageDraw
import random, math, numpy as np
ROOT=Path(__file__).resolve().parents[1]
S=1024
rng=random.Random(731942+15)
im=Image.new('L',(S,S),127)
draw=ImageDraw.Draw(im)
# 2m repeat: blades ~2-6 cm long. Draw across opposite edges as needed.
for _ in range(2600):
    x=rng.uniform(0,S); y=rng.uniform(0,S); ang=rng.uniform(0,math.tau); length=rng.uniform(.018,.065)*S/2
    dx,dy=math.cos(ang),math.sin(ang); nx,ny=-dy,dx
    width=rng.uniform(.004,.015)*S/2; val=rng.randrange(65,198)
    poly=[(x+nx*width/2,y+ny*width/2),(x+dx*length,y+dy*length),(x-nx*width/2,y-ny*width/2)]
    for ox in (-S,0,S):
        for oy in (-S,0,S):
            if max(p[0]+ox for p in poly)<0 or min(p[0]+ox for p in poly)>=S or max(p[1]+oy for p in poly)<0 or min(p[1]+oy for p in poly)>=S:continue
            draw.polygon([(p[0]+ox,p[1]+oy) for p in poly],fill=val)
# Wrap padding before resizing to preserve the repeat at mip levels.
a=np.asarray(im);pad=np.pad(a,8,mode='wrap');small=Image.fromarray(pad).resize(((S+16)//2,)*2,Image.Resampling.LANCZOS).crop((4,4,4+512,4+512))
path=ROOT/'assets/terrain/textures/carpet_detail.png';small.convert('RGB').save(path,optimize=True)
print(path.relative_to(ROOT), small.size)
