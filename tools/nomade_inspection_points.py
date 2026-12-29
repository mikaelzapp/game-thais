from pathlib import Path
import json,numpy as np
from PIL import Image
P=Path(__file__).resolve().parents[1]; p=P/'generated/snapshots/v001'; d=json.loads((p/'manifest.json').read_text())['islands'][0]; t=np.fromfile(p/'nomade/top.bin','<f4').reshape(d['rows'],d['cols'],3);v=P/'generated/vegetation/v001/nomade';a=np.fromfile(v/'instances.bin','<f4').reshape(-1,7);ix=json.loads((v/'index.json').read_text())['index'];ec=np.asarray(Image.open(P/'assets/nomade/textures/ecology.png'))/255
# Actual raster vertices or existing roots; no arbitrary y. Exclude reserves for free scenic points.
pts=t.reshape(-1,3);px=np.rint((pts[:,0]/600+.5)*511).astype(int).clip(0,511);pz=np.rint((pts[:,2]/500+.5)*511).astype(int).clip(0,511);e=ec[pz,px];ok=(pts[:,1]>8)&(e[:,1]<.05)&(e[:,3]<.3);wet=np.fromfile(P/'generated/hydrology/v001/nomade/wetness.bin',np.uint8).reshape(-1);oldwet=np.fromfile(p/'nomade/wet.bin',np.uint8).reshape(-1);ok&=(oldwet==0)
# Select dry candidates near lake actual geometry, not original polygon center.
hyd=P/'generated/hydrology/v001/nomade';print(list(hyd.iterdir()));water=np.fromfile(hyd/'water.bin','<f4').reshape(-1,3) if (hyd/'water.bin').exists() else np.array([[37.5,25.9,-54.6875]])
# water data may be triangles with repeats; find closest horizontally
wd=np.min(np.linalg.norm(pts[:,None,[0,2]]-water[None,:,[0,2]],axis=2),axis=1); lake_score=-abs(wd-5)-np.abs(pts[:,1]-np.median(water[:,1]))*.1
choices={}
def choose(name,score,valid=ok):
 i=np.argmax(np.where(valid,score,-1e10));assert valid[i];choices[name]=pts[i]
choose('floresta',e[:,0]-.1*e[:,2]);choose('colina',pts[:,1]/45-e[:,0]*.7);choose('lago',lake_score,ok&(wd>1.0)&(wd<60));choose('solo',-abs(pts[:,1]-28)/45-e[:,0]*.7);choose('grama',-abs(pts[:,1]-22)/45-e[:,0]*.8)
marks={key:np.array([m['x'],m['y'],m['z']]) for key,m in zip(['fogueira','praia','jangada','caverna'],d['markers'])}
def row(name,point,height,look):return {'name':name,'base_local':[float(x) for x in point],'camera_local':[float(x) for x in point+[0,height,0]],'look_local':[float(x) for x in look]}
rows=[row('Praia inicial',marks['praia'],2.4,marks['praia']+[0,-.4,45]),row('Clareira do nomade',marks['fogueira'],2.2,marks['fogueira']+[35,0,-20]),row('Interior da floresta',choices['floresta'],2.2,choices['floresta']+[12,1,-15]),row('Colina aberta',choices['colina'],2.3,choices['colina']+[30,-5,-55]),row('Margem do lago',choices['lago'],2.2,water[np.argmin(np.linalg.norm(water[:,[0,2]]-choices['lago'][[0,2]],axis=1))]),row('Entrada da caverna',marks['caverna'],2.1,marks['caverna']+[-10,-.3,-8]),row('Fabricacao da jangada',marks['jangada'],2.2,marks['jangada']+[25,-2,35]),row('Vista panoramica',marks['fogueira'],125,[20,12,-15]),row('Solo de perto',choices['solo'],.65,choices['solo']+[1,0,-1]),row('Grama de perto',choices['grama'],.85,choices['grama']+[2,0,-2])]
(P/'resources/nomade/inspection_points.json').write_text(json.dumps(rows,indent=2));print(rows)
