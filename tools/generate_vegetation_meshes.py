"""Small original low-poly plants with distinct silhouettes. Metres, root at y=0."""
from pathlib import Path
import json, math
import numpy as np
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/vegetation'; OUT.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(90213)
def col(h):return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)])
BARK=col('63503b'); LEAF=col('506b36'); PINE=col('34533a'); DRY=col('766452')
class Mesh:
 def __init__(self):self.v=[];self.n=[];self.c=[]
 def tri(self,a,b,c,color):
  a,b,c=map(lambda p:np.array(p,float),(a,b,c)); n=np.cross(b-a,c-a);l=np.linalg.norm(n)
  if l<1e-8:return
  n/=l; shade=rng.uniform(.87,1.13);rgb=np.clip(color*shade,0,1)
  for p in (a,c,b): # Godot uses clockwise winding.
   self.v.extend(p);self.n.extend(n);self.c.extend(rgb)
 def tube(self,a,b,r0,r1,color,sides=7):
  a,b=np.array(a,float),np.array(b,float);ax=b-a;ax/=np.linalg.norm(ax);u=np.cross(ax,[0,0,1] if abs(ax[2])<.95 else [1,0,0]);u/=np.linalg.norm(u);v=np.cross(ax,u)
  pts=[u*np.cos(t)+v*np.sin(t) for t in np.arange(sides)*2*np.pi/sides]
  for i in range(sides):
   j=(i+1)%sides;p=a+pts[i]*r0;q=a+pts[j]*r0;r=b+pts[j]*r1;s=b+pts[i]*r1
   self.tri(p,q,r,color);self.tri(p,r,s,color);self.tri(a,q,p,color);self.tri(b,s,r,color)
 def blob(self,center,scale,color,sides=8,rings=4):
  c=np.array(center);scale=np.array(scale);grid=[]
  for k in range(1,rings):
   th=np.pi*k/rings; ring=[]
   for i in range(sides):
    a=2*np.pi*i/sides+k*.27;r=rng.uniform(.84,1.12);ring.append(c+scale*np.array([np.sin(th)*np.cos(a)*r,np.cos(th),np.sin(th)*np.sin(a)*r]))
   grid.append(ring)
  top=c+scale*np.array([0,1,0]);bot=c-scale*np.array([0,1,0]);
  def face(a,b,d):
   if np.dot(np.cross(b-a,d-a),(a+b+d)/3-c)<0:b,d=d,b
   self.tri(a,b,d,color)
  for i in range(sides):
   j=(i+1)%sides;face(top,grid[0][i],grid[0][j]);face(bot,grid[-1][j],grid[-1][i]);
   for k in range(len(grid)-1):face(grid[k][i],grid[k+1][i],grid[k+1][j]);face(grid[k][i],grid[k+1][j],grid[k][j])
 def blade(self,root,direction,height,width,color,bend=.5):
  root=np.array(root,float);d=np.array(direction,float);side=np.array([-d[2],0,d[0]]);side/=max(np.linalg.norm(side),1e-8)
  m=root+np.array([0,height*.52,0])+d*height*bend*.28;t=root+np.array([0,height,0])+d*height*bend
  a=root-side*width/2;b=root+side*width/2;c=m+side*width*.31;e=m-side*width*.31
  self.tri(a,b,c,color*.83);self.tri(a,c,e,color*.94);self.tri(e,c,t,color*1.12)
 def leaf(self,a,b,width,color):
  a,b=np.array(a,float),np.array(b,float);d=b-a;side=np.cross(d,[0,1,0]);side/=max(np.linalg.norm(side),1e-9);m=(a+b)/2+np.array([0,width*.16,0]);self.tri(a,m+side*width/2,b,color);self.tri(a,b,m-side*width/2,color*.91)
 def save(self,name):
  assert len(self.v)==len(self.n)==len(self.c) and self.v
  (OUT/f'{name}.json').write_text(json.dumps({'vertices':np.round(self.v,4).tolist(),'normals':np.round(self.n,5).tolist(),'colors':np.round(self.c,4).tolist()},separators=(',',':')))
def direction(a):return np.array([math.cos(a),0,math.sin(a)])
def grass(name,h,spread,count,color):
 m=Mesh()
 for i in range(count):
  a=rng.uniform(0,2*np.pi);root=direction(a)*rng.uniform(0,spread);m.blade(root,direction(rng.uniform(0,2*np.pi)),h*rng.uniform(.38,1.1),rng.uniform(.025,.075)*h/.5,color,rng.uniform(.2,.8))
 m.save(name)
grass('grass',.48,.85,31,col('6f8440'));grass('tuft',.86,.64,24,col('7a8b4c'));grass('coastal',.75,.56,28,col('9a9b59'));grass('reed',1.45,.5,19,col('6c7747'))
m=Mesh()
for i in range(7):
 a=rng.uniform(0,2*np.pi);d=direction(a);root=d*rng.uniform(0,.15);end=root+d*rng.uniform(.38,.9)+np.array([0,rng.uniform(.3,.7),0]);m.tube(root,end,.009,.005,col('6c8142'),4)
 for j in range(1,5):
  t=j/6;p=root+(end-root)*t;side=direction(a+np.pi/2);l=.22*np.sin(np.pi*t)
  for sign in (-1,1):m.leaf(p,p+side*l*sign+d*.10+np.array([0,.045,0]),.085,col('648848'))
m.save('fern')
m=Mesh()
for i in range(4):
 d=direction(rng.uniform(0,6.28));b=d*rng.uniform(0,.45);h=rng.uniform(.27,.55);tip=b+[0,h,0];m.tube(b,tip,.015,.008,col('56733b'),5)
 for j in range(5):
  dr=direction(j*2*np.pi/5);m.leaf(tip,tip+dr*.10+np.array([0,.035,0]),.095,col(['d2c692','c8a2aa','b3adc9'][i%3]))
 m.blob(tip+[0,.03,0],[.043,.025,.043],col('c2a050'),5,3)
m.save('flower')
m=Mesh()
for i in range(3):
 b=direction(rng.uniform(0,6.28))*rng.uniform(0,.45);h=rng.uniform(.14,.32);m.tube(b,b+[0,h,0],.035,.028,col('d2c4a9'),6);m.blob(b+[0,h,0],[h*.65,h*.34,h*.65],col('9c7150'),9,4)
m.save('mushroom')
m=Mesh()
for i in range(8):
 d=direction(rng.uniform(0,6.28));b=d*rng.uniform(.0,.65);top=b+[0,rng.uniform(.55,1.05),0];m.tube([0,0,0],top,.045,.015,BARK,5);m.blob(top,[.42,.38,.40],col('647a42'),7,4)
m.save('bush')
for name,height,wide,palette,layers in [('pine',12,2.5,PINE,5),('conifer',8,2.1,col('526c4b'),6)]:
 m=Mesh();m.tube([0,0,0],[.15,height,0],.26,.055,BARK,9)
 for j in range(layers):
  y=height*(.25+j*.64/layers);r=wide*(1-j/(layers+1));end=[.12,y+height*.32,0];m.tube([0,y,0],end,r,.04,palette,10)
  for k in range(3):
   a=k*2*np.pi/3+j*1.1;d=direction(a);m.blob(np.array([0,y+.35,0])+d*r*.65,[r*.40,.65,r*.40],palette,6,3)
 m.save(name)
for name,h,r,palette in [('oak',8,2.5,col('617747')),('ancient',16,4.2,col('536c38'))]:
 m=Mesh();m.tube([0,0,0],[.25,h*.83,.12],r*.18,r*.055,BARK,10)
 for k in range(6):
  d=direction(k*2*np.pi/6+.2);base=d*r*.22;tip=d*r*.73+[0,h*rng.uniform(.67,.93),0];m.tube([0,h*.42,0],tip,r*.065,r*.022,BARK,7);m.blob(tip,[r*.7,r*.52,r*.64],palette,9,4)
  if name=='ancient':m.tube(d*r*.70+[0,.05,0],[0,h*.13,0],r*.045,r*.1,BARK,6)
 m.blob([0,h*.96,0],[r*.72,r*.56,r*.75],palette,10,4);m.save(name)
m=Mesh()
for i in range(5):
 b=direction(rng.uniform(0,6.28))*rng.uniform(.05,.65);h=rng.uniform(4.2,7.8);d=direction(rng.uniform(0,6.28))*.22;m.tube(b,b+[0,h,0]+d,.062,.042,col('87934c'),6)
 for j in range(1,6):
  p=b+[0,h*j/6,0]+d*j/6;m.tube(p-[0,.025,0],p+[0,.025,0],.069,.069,col('b0ab72'),6)
  if j>4:
   v=direction(j*2.4+i);m.leaf(p,p+v*.65+[0,.18,0],.18,col('78974c'))
m.save('bamboo')
m=Mesh();h=8;m.tube([0,0,0],[.65,h,0],.24,.14,col('8b7458'),9)
for k in range(9):
 d=direction(k*2*np.pi/9);a=np.array([.65,h,0]);b=a+d*1.5+[0,.8,0];c=a+d*3.1+[0,-.65,0];m.tube(a,b,.06,.035,col('8b9852'),5);m.tube(b,c,.035,.012,col('8b9852'),5)
 for j in range(1,12):
  t=j/12;p=(1-t)**2*a+2*(1-t)*t*b+t*t*c;s=direction(k*2*np.pi/9+np.pi/2);l=.82*np.sin(np.pi*t)
  for sign in (-1,1):m.leaf(p,p+s*l*sign+d*.33+[0,-.16,0],.24,col('66854b'))
m.save('palm')
m=Mesh();m.tube([0,0,0],[.35,7,0],.35,.045,DRY,8)
for j in range(6):
 d=direction(j*2.4);p=np.array([.2,2.5+j*.58,0]);end=p+d*rng.uniform(1.1,2.0)+[0,rng.uniform(.45,1.6),0];m.tube(p,end,.13,.022,DRY,6);m.tube((p+end)/2,end+d*.3+[0,.7,0],.07,.01,DRY,5)
m.save('dead_tree')
m=Mesh();m.tube([-1.8,.39,0],[1.8,.39,.15],.39,.29,BARK,10);m.tube([1.79,.39,.15],[1.81,.39,.15],.25,.25,col('b39669'),10);m.blob([-.65,.62,.03],[.52,.15,.28],col('607346'),7,3);m.save('log')
m=Mesh()
for i in range(3):m.blob(direction(i*2.4)*.27+[0,.22,0],[.42,.34,.35],col('8a8b81'),7,3)
m.save('rock')
m=Mesh()
for i in range(5):
 b=direction(i*2.4)*.22;h=rng.uniform(.5,1.3);t=b+direction(i*2.4)*.19+[0,h,0];m.tube(b,t-[0,h*.2,0],.14,.12,col('809eb5'),5);m.tube(t-[0,h*.2,0],t,.12,.001,col('a1c8d0'),5)
m.save('crystal')
# Coarse silhouettes for medium/far decoration levels (not the terrain LOD).
for name,h,r,palette in [('pine',12,2.5,PINE),('conifer',8,2.1,col('526c4b'))]:
 m=Mesh();m.tube([0,0,0],[.1,h,0],.24,.05,BARK,5)
 for j in range(3):
  y=h*(.26+j*.18);m.tube([0,y,0],[.1,y+h*.42,0],r*(1-j*.24),.035,palette,6)
 m.save(name+'_distant')
for name,h,r,palette in [('oak',8,2.5,col('617747')),('ancient',16,4.2,col('536c38'))]:
 m=Mesh();m.tube([0,0,0],[.2,h*.84,0],r*.17,r*.05,BARK,6)
 for k in range(3):
  d=direction(k*2*np.pi/3);m.blob(d*r*.57+[0,h*.79,0],[r*.8,r*.55,r*.8],palette,6,3)
 m.blob([0,h*.97,0],[r*.65,r*.44,r*.65],palette,6,3);m.save(name+'_distant')
m=Mesh();m.tube([0,0,0],[.65,8,0],.24,.14,col('8b7458'),6)
for k in range(7):
 d=direction(k*2*np.pi/7);a=np.array([.65,8,0]);m.leaf(a,a+d*3+[0,-.45,0],1.0,col('66854b'))
m.save('palm_distant')
m=Mesh()
for k in range(4):
 d=direction(k*2.4);a=d*.45;tip=a+[0,6.2+k*.3,0];m.tube(a,tip,.062,.04,col('87934c'),5)
 for j in range(3):m.leaf(tip-[0,j*.65,0],tip+d*.75-[0,j*.65-.25,0],.24,col('78974c'))
m.save('bamboo_distant')
m=Mesh()
for k in range(4):m.blob(direction(k*2.4)*.4+[0,.65,0],[.55,.49,.5],col('647a42'),6,3)
m.save('bush_distant')
m=Mesh();m.tube([0,0,0],[.35,7,0],.3,.05,DRY,5)
for k in range(4):
 p=np.array([.2,2.5+k*.8,0]);m.tube(p,p+direction(k*2.4)*1.6+[0,1.2,0],.12,.02,DRY,4)
m.save('dead_tree_distant')
print('Models:',len(list(OUT.glob('*.json'))))
