"""Headless simplification, in glTF Y-up coordinates, retaining scan UVs."""
import sys,json,hashlib
from pathlib import Path
import numpy as np
import bpy
TOOLS=Path(__file__).resolve().parent
sys.path.insert(0,str(TOOLS))
from nomade_blend import simplify
cache=TOOLS.parent.parent/'nomade_tools_017a'
red=cache/'simplified'
for file in sorted((cache/'inputs').glob('*.json')):
    for row in json.loads(file.read_bytes())['rows']:
        for entry in row['levels'][0]:
            if not entry['budget']:continue
            src=file.with_name(entry['part']+'.npz')
            h=hashlib.sha256(src.read_bytes()).hexdigest()
            source=np.load(src)
            part=tuple(source[k] for k in ['v','f','u'])
            for i,count in enumerate(entry['budget']):
                p=red/(entry['part']+'_'+str(i)+'.npz')
                if p.exists():
                    data=np.load(p)
                    if str(data['source'])==h and int(data['cap'])==count:
                        part=tuple(data[k] for k in ['v','f','u'])
                        continue
                count=min(count,len(part[1]) if not i else max(20,int(.58*len(part[1]))))
                result=simplify(part,count)
                if len(result[1])<8:raise ValueError(entry)
                v,f,u=result
                print(entry['part'],i,len(part[1]),'->',len(f),flush=True)
                np.savez(p,v=v,f=f,u=u,source=h,cap=entry['budget'][i])
                part=result
print('PASS headless decimation')