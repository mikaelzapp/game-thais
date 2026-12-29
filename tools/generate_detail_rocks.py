"""Refine the existing three-rock cluster with shared, projected edge midpoints.
Original vertices and base footprint retained. Only near decorative mesh changes.
"""
from pathlib import Path
import json,numpy as np
ROOT=Path(__file__).resolve().parents[1]
d=json.loads((ROOT/'assets/vegetation/rock.json').read_text());p=np.array(d['vertices']).reshape(-1,3);c=np.array(d['colors']).reshape(-1,3)
v,idx=np.unique(p,axis=0,return_inverse=True);faces=idx.reshape(-1,3)
colors=np.zeros_like(v);cnt=np.zeros(len(v));np.add.at(colors,idx,c);np.add.at(cnt,idx,1);colors/=cnt[:,None]
parents=list(range(len(v)))
def root(i):
 while parents[i]!=i:parents[i]=parents[parents[i]];i=parents[i]
 return i
for a,b,c in faces:
 parents[root(int(b))]=root(int(a));parents[root(int(c))]=root(int(a))
components={}
for i in range(len(v)):components.setdefault(root(i),[]).append(i)
params={}
for k,ids in components.items():
 pts=v[ids];cen=(pts.min(0)+pts.max(0))/2;sc=np.maximum((pts.max(0)-pts.min(0))/2,1e-4)
 for i in ids:params[i]=(cen,sc)
verts=list(v);cs=list(colors);mid={}
def edge(a,b):
 a,b=int(a),int(b);k=tuple(sorted((a,b)))
 if k in mid:return mid[k]
 pa,pb=v[a],v[b];cen,sc=params[a];q,r=(pa-cen)/sc,(pb-cen)/sc;avg=(q+r)/2;length=np.linalg.norm(avg)
 flat=(pa+pb)/2;proj=cen+avg/max(length,1e-9)*(np.linalg.norm(q)+np.linalg.norm(r))/2*sc
 pt=flat*.35+proj*.65
 # Do not enlarge outside the original cluster bounds or lower its root footprint.
 ids=components[root(a)];pt=np.clip(pt,v[ids].min(0),v[ids].max(0))
 kidx=len(verts);verts.append(pt);cs.append((colors[a]+colors[b])/2);mid[k]=kidx;return kidx
new=[]
for a,b,c in faces:
 ab,bc,ca=edge(a,b),edge(b,c),edge(c,a);new.extend([(a,ab,ca),(ab,b,bc),(ca,bc,c),(ab,bc,ca)])
verts=np.asarray(verts);cs=np.asarray(cs);new=np.asarray(new);tri=verts[new];# Godot clockwise
cross=np.cross(tri[:,2]-tri[:,0],tri[:,1]-tri[:,0]);length=np.linalg.norm(cross,axis=1);assert (length>1e-10).all();face_norm=cross/length[:,None]
norm=np.zeros_like(verts)
for j in range(3):np.add.at(norm,new[:,j],cross)
norm/=np.maximum(np.linalg.norm(norm,axis=1)[:,None],1e-9)
ns=norm[new]*.72+face_norm[:,None,:]*.28;ns/=np.maximum(np.linalg.norm(ns,axis=-1)[...,None],1e-9)
result={'vertices':np.round(tri,6).ravel().tolist(),'normals':np.round(ns,6).ravel().tolist(),'colors':np.round(cs[new],5).ravel().tolist(),'source_faces':len(faces),'triangles':len(new)}
path=ROOT/'assets/detail/rock_near.json';path.write_text(json.dumps(result,separators=(',',':'))+'\n')
print(f'{len(faces)} -> {len(new)} triangles, {len(components)} connected rock masses')
