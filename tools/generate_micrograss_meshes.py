"""Original curved blade meshes: deterministic, no external assets."""
from pathlib import Path
import json,math,random
import numpy as np
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'assets/micrograss'
OUT.mkdir(parents=True,exist_ok=True)
def mesh(level,flower=False):
    rng=random.Random(3821+level*53+int(flower)*71); v=[];norm=[];color=[]
    def tri(a,b,c,cols):
        for p,co in zip([a,b,c],cols):
            v.extend(map(float,p));norm.extend([0.,1.,0.]);color.extend(co)
    def blade(x,z,a,h,width,bend,sections):
        d=np.array([math.cos(a),0,math.sin(a)]);side=np.array([-d[2],0,d[0]]);base=np.array([x,0,z]); rings=[];cols=[]
        for t in np.linspace(0,1,sections+1):
            p=base+np.array([0,h*t,0])+d*(bend*t*t); half=width*.5*(1-t*.85)
            rings.append((p-side*half,p+side*half));cols.append([.52+.40*t,.60+.39*t,.43+.49*t])
        for j in range(sections-1):
            a0,a1=rings[j];b0,b1=rings[j+1];tri(a0,b0,a1,[cols[j],cols[j+1],cols[j]]);tri(a1,b0,b1,[cols[j],cols[j+1],cols[j+1]])
        a0,a1=rings[-2];tip=(rings[-1][0]+rings[-1][1])*.5;tri(a0,tip,a1,[cols[-2],cols[-1],cols[-2]])
    num,seg=[(7,3),(4,2),(3,1)][level]
    for i in range(num):
        angle=i*2.39996+rng.uniform(-.65,.65);x=rng.uniform(-.13,.13);z=rng.uniform(-.13,.13)
        blade(x,z,angle,rng.uniform(.14,.40),rng.uniform(.030,.065),rng.uniform(.035,.18),seg)
    if flower:
        for i in range(2):
            a=i*math.pi*.9;blade(.025,0,a,.27,.022,.04,2)
        # Five pale yellow/cream petals and central disc; explicit mesh, no transparency.
        center=np.array([.02,.275,0]); petal_color=[1.0,.94,.58];mid=[.96,.70,.22]
        for i in range(5):
            a=i*math.tau/5;d=np.array([math.cos(a),0,math.sin(a)]);side=np.array([-d[2],0,d[0]]);p=center+d*.047+np.array([0,.014,0]);tri(center+side*.012,p,center-side*.012,[mid,petal_color,mid])
    return {'vertices':[round(x,6) for x in v],'normals':norm,'colors':[round(x,5) for x in color],'triangles':len(v)//9}
for l in range(3):
    (OUT/f'grass_{l}.json').write_text(json.dumps(mesh(l),separators=(',',':'))+'\n')
(OUT/'flower.json').write_text(json.dumps(mesh(0,True),separators=(',',':'))+'\n')
