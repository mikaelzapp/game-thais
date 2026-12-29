"""Select optional authored preset brush centers adjacent to, never inside, narrative reserves."""
import json,numpy as np
from bake_micrograss import ROOT,snapshot
from refine_hydrology import topo
src=snapshot();m=json.loads((src/'manifest.json').read_text());n=m['resolution'];s,t=topo(n,0);logical=s[t];out=[]
for d in m['islands']:
 iid=d['id']
 if iid not in ('nomade','reino','planicies','ancestral','jardim','ventos'):continue
 p=np.fromfile(src/iid/'top.bin',dtype='<f4').reshape(d['rows'],d['cols'],3)
 folder=ROOT/'generated/micrograss'/src.name/iid;idx=json.loads((folder/'index.json').read_text())['index'];ids=np.fromfile(folder/'triangles.bin',dtype='<i4');mark=d['markers'][0];center=np.array([mark['x'],mark['z']]);best=None
 for key,entries in idx.items():
  tx,tz=map(int,key.split('_'))
  for e in entries:
   bbox=np.array(e[3:9]).reshape(2,3);c=(bbox[0]+bbox[1])*.5;rad=12.
   dist=np.linalg.norm(c[[0,2]]-center)
   if e[9]<100 or (best and dist>best[0]+25):continue
   g=logical[ids[e[1]:e[1]+e[2]]];verts=p[g[:,:,1]+tz*n,g[:,:,0]+tx*n];points=verts.mean(1)
   for pos in points:
    if any(np.linalg.norm(pos[[0,2]]-np.array([mk['x'],mk['z']]))<mk['radius']+rad+2 for mk in d['markers']):continue
    dis=np.linalg.norm(pos[[0,2]]-center)
    if best is None or dis<best[0]:best=(dis,pos)
 if best:
  pos=best[1];out.append({'island':iid,'x':float(pos[0]),'z':float(pos[2]),'radius':12,'mode':'add','label':'Reforço inicial sugerido ao redor de área narrativa, fora da reserva'})
(ROOT/'resources/micrograss_brushes.json').write_text(json.dumps({'version':'micrograss_v1','brushes':out},indent=2,ensure_ascii=False)+'\n')
print('Preset reinforcement zones:',len(out))
