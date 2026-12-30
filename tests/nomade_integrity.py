"""Read-only check of the protected baseline and binary glTF library. No editor or bake."""
from pathlib import Path
import json
import struct
import sys
import numpy as np
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
import import_nomade_assets as library

def read(path):
    return json.loads(path.read_text(encoding='utf8'))

def audit_glb(path, record, cap, aid):
    library.validate_gltf(path)
    raw=path.read_bytes()
    size=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+size])
    start=28+size
    assert len(doc['meshes'])==len(doc['nodes'])==1
    assert len(doc['materials'])==record['materials']==len(doc['meshes'][0]['primitives'])
    assert len(doc['images'])==3*record['materials']
    assert doc['buffers'][0]['byteLength']==len(raw)-start
    def attr(index,n):
        desc=doc['accessors'][index]
        view=doc['bufferViews'][desc['bufferView']]
        assert view['byteLength']==desc['count']*n*4
        data=np.frombuffer(raw,offset=start+view['byteOffset'],count=desc['count']*n,
                           dtype='<u4' if n==1 else '<f4').reshape(-1,n)
        assert np.isfinite(data).all()
        return data
    total=0
    heights=[]
    for p in doc['meshes'][0]['primitives']:
        a=p['attributes']
        vertices=attr(a['POSITION'],3)
        normals=attr(a['NORMAL'],3)
        uv=attr(a['TEXCOORD_0'],2)
        assert len(vertices)==len(normals)==len(uv)>2 and np.ptp(uv)>0
        assert np.max(abs(np.linalg.norm(normals,axis=1)-1))<1e-4
        index=attr(p['indices'],1).reshape(-1,3)
        assert len(index)>0 and index.max()<len(vertices)
        tri=vertices[index].astype('d')
        area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
        assert np.all(area>0),(path,area.min())
        heights.extend([vertices[:,1].min(),vertices[:,1].max()])
        total+=len(index)
    assert abs(min(heights))<.00001 and abs(max(heights)-record['height_m'])<.00001
    assert 0<total==record['triangles']<=cap,(path,total)
    for image in doc['images']:
        assert image['uri'].startswith(aid) and '/' not in image['uri']
        if record['lod']==0:
            with Image.open(path.parent/image['uri']) as im:
                assert im.size==(1024,1024)
                if '_color.' in image['uri'] and aid not in ('pine_roots','tree_stump_01'):
                    if '_bark_' not in image['uri'] and '_trunk_' not in image['uri']:
                        assert im.getextrema()[3]==(0,255)
                im.load()
    return total

def main():
    before=read(ROOT/'docs/01_6_1/baseline.json')
    allowed_edits={'scripts/'+x+'.gd' for x in ['controller','world','micrograss','carpet_grass','island']}
    protected=[p for p in before if (p.startswith(('generated/','assets/','resources/','scripts/','scenes/')) or p=='project.godot')
               and not p.startswith(('resources/nomade/','scripts/nomade/')) and p not in allowed_edits]
    for name in protected:
        assert library.digest(ROOT/name)==before[name],name
    snapshot={p.relative_to(ROOT).as_posix() for p in (ROOT/'generated').rglob('*') if p.is_file() and p.suffix not in ('.uid','.import')}
    assert snapshot=={p for p in before if p.startswith('generated/')}
    world=read(ROOT/'generated/snapshots/v001/manifest.json')
    assert len(world['islands'])==16 and sum(i['nx']*i['nz'] for i in world['islands'])==2252
    print('PASS SHA-256',len(protected),'unchanged files including',len(snapshot),'generated files and project.godot. 16 islands / 2252 chunks')
    manifest=library.get_manifest()
    models=[e for e in manifest['assets'] if e['id'] in library.MODELS]
    assert len(models)==14
    levels=np.zeros(4,dtype=int)
    for e in models:
        aid=e['id']
        caps=[12000,4000,1200,400] if e['category']=='tree' else ([96,48,24,12] if aid=='grass_bermuda_01' else [450,160,60,30])
        assert len(e['lods'])==4 and e['status']=='processed'
        tris=[]
        for i,row in enumerate(e['lods']):
            path=library.OUT/'models'/aid/f'lod{i}.glb'
            assert row['file']==path.name and row['lod']==i
            tris.append(audit_glb(path,row,caps[i],aid))
        assert all(a>b for a,b in zip(tris,tris[1:]))
        levels+=tris
        print('PASS',aid,tris)
    print('PASS integrity. 56 GLBs. Alternative LOD bank totals',levels.tolist())
if __name__=='__main__':
    main()