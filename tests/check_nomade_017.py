"""Offline integrity, physical scale, isolation and distribution checks. No runtime claims."""
from pathlib import Path
import hashlib
import json
import struct
import sys
import zlib
from zipfile import ZipFile
import numpy as np
from PIL import Image, ImageDraw

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from import_nomade_017 import FILES,IDS,CONF,OUT,RAW,digest
from refine_hydrology import topo


def load(path):
    return json.loads(path.read_text(encoding='utf8'))


def glb(path,level):
    b=path.read_bytes()
    magic,ver,size,n,chunk=struct.unpack_from('<4sIIII',b)
    assert (magic,ver,size,chunk)==(b'glTF',2,len(b),0x4e4f534a)
    d=json.loads(b[20:20+n])
    assert len(d['nodes'])==len(d['meshes'])==1 and 'matrix' not in d['nodes'][0]
    assert len(d['materials'])==len(d['meshes'][0]['primitives'])
    def array(i,width):
        a=d['accessors'][i]
        v=d['bufferViews'][a['bufferView']]
        assert v['byteLength']==a['count']*width*4
        raw=np.frombuffer(b,offset=28+n+v['byteOffset'],count=a['count']*width,
                          dtype='<u4' if width==1 else '<f4').reshape(-1,width)
        assert np.isfinite(raw).all()
        return raw
    for item in d['images']:
        p=(path.parent/item['uri']).resolve()
        assert p.is_file() and (p.parent==path.parent or p.parent==ROOT/'assets/nomade/processed/models/pine_tree_01')
    clouds=[]
    count=0
    for prim in d['meshes'][0]['primitives']:
        attrs=prim['attributes']
        v=array(attrs['POSITION'],3)
        normals=array(attrs['NORMAL'],3)
        uv=array(attrs['TEXCOORD_0'],2)
        faces=array(prim['indices'],1).reshape(-1,3)
        assert np.max(np.abs(np.linalg.norm(normals,axis=1)-1))<.0002
        assert len(v)==len(uv)==len(normals) and np.ptp(uv,axis=0).min()>.00001
        assert len(faces)>0 and faces.max()<len(v)
        t=v[faces].astype(float)
        assert np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1).min()>1e-13,path
        m=d['materials'][prim['material']]
        for slot in [m['normalTexture'],m['occlusionTexture'],m['pbrMetallicRoughness']['baseColorTexture'],
                     m['pbrMetallicRoughness']['metallicRoughnessTexture']]:
            assert d['textures'][slot['index']]['source']<len(d['images'])
        clouds.append(v)
        count+=len(faces)
    pts=np.concatenate(clouds)
    assert abs(pts[:,1].min())<.0005 and np.allclose(np.ptp(pts,axis=0),level['dimensions'],atol=.0001)
    assert np.max(abs(pts[:,[0,2]].mean(0)))<np.ptp(pts,axis=0).max()
    assert count==level['triangles'] and digest(path)==level['sha256']
    settings=Path(str(path)+'.import').read_text()
    assert 'meshes/generate_lods=false' in settings
    return count


def audit_assets():
    lock=load(CONF/'allowed_assets_017.json')
    bank=load(CONF/'manifest_017.json')
    assert digest(CONF/'allowed_assets_017.json')==bank['allowlist_sha256']
    assert digest(CONF.parent/'allowed_assets.json')==lock['base_sha256']
    assert len(set(lock['inherited']))==17 and set(lock['inherited']).isdisjoint(IDS)
    assert lock['additional']==IDS and set(bank['assets'])==set(IDS)
    assert set(lock['sources'])==set(FILES)
    if RAW.is_dir() and any(RAW.glob('*.zip')):
        assert (RAW/'.gdignore').exists()
        for name,h in lock['sources'].items():
            assert digest(RAW/name)==h
            with ZipFile(RAW/name) as z:assert z.testzip() is None,name
        print('PASS 11 original ZIPs SHA-256 and CRC')
    else:print('SKIP original ZIPs (runtime checkout)')
    files=set()
    for aid,e in bank['assets'].items():
        assert load(OUT/aid/'receipt.json')==e
        for file,m in e['maps'].items():
            p=OUT/aid/file
            assert digest(p)==m['sha256']
            with Image.open(p) as im:
                assert list(im.size)==m['size'] and max(im.size) in [1024,2048]
                if file.endswith('_color.png') and ('twig' in file or e['role']=='plant'):
                    assert im.getextrema()[3]==(0,255)
        for v in e['variants']:
            assert .02<v['height_m']<10 and len(v['lods'])==4
            counts=[]
            for l in v['lods']:
                p=OUT/aid/l['file']
                assert p not in files and abs(l['dimensions'][1]-v['height_m'])<.001
                files.add(p)
                counts.append(glb(p,l))
            assert all(a>b for a,b in zip(counts,counts[1:])),counts
            print('PASS',v['name'],counts,'m',np.round(v['lods'][0]['dimensions'],3).tolist())
    assert len(files)==116 and files==set(OUT.glob('*/*.glb'))
    for name,h in load(OUT/'pine_tree_01/receipt.json').items():
        assert digest(OUT/'pine_tree_01'/name)==h
    maps=list(OUT.glob('*/*.png'))
    assert len(maps)==42
    for p in maps:
        settings=Path(str(p)+'.import').read_text()
        assert 'compress/mode=2' in settings and 'mipmaps/generate=true' in settings and '"vram_texture": true' in settings,p
    print('PASS 27 IDs, 116 GLBs and 42 optimized maps. UV, normals, materials, pivots, bounds, VRAM settings, mipmaps.')


def audit_landscape():
    log=ROOT/'docs/01_6_1/baseline.json'
    previous={name:h for name,h in load(log).items() if name.startswith('generated/') or name=='project.godot'}
    assert {p.relative_to(ROOT).as_posix() for p in (ROOT/'generated').rglob('*') if p.is_file() and p.suffix not in ['.import','.uid']}==set(previous)-{'project.godot'}
    assert len(previous)==178 and all(digest(ROOT/p)==h for p,h in previous.items())
    print('PASS 177 generated files and project.godot byte-identical')
    land=load(CONF/'landscape_017.json')
    for key,h in land['sha256'].items():assert digest(ROOT/key)==h,key
    manifest=load(ROOT/'generated/snapshots/v001/manifest.json')
    assert len(manifest['islands'])==16
    nomade=next(i for i in manifest['islands'] if i['id']=='nomade')
    water=ROOT/'generated/hydrology/v001/nomade'
    vertices=np.fromfile(water/'water.bin','<f4').reshape(-1,3)
    image=Image.new('L',(2400,2000))
    for name,grp in load(water/'index.json')['index'].items():
        if name.endswith('_0'):
            offset,n=grp['fresh']
            for tri in vertices[offset:offset+n].reshape(-1,3,3):
                ImageDraw.Draw(image).polygon([((x+300)*4,(z+250)*4) for x,y,z in tri],fill=1)
    mask=np.asarray(image)
    v=np.fromfile(ROOT/'generated/snapshots/v001/nomade/top.bin','<f4').reshape(65,97,3)
    lookup,indices=topo(32,0)
    fans=np.zeros((64,96),bool)
    for x0 in range(0,96,32):
        for z0 in range(0,64,32):
            for tri in lookup[indices]+[x0,z0]:
                a,b=tri.min(0)
                fans[b,a]|=bool(((tri==[a,b]).all(1)).any() and ((tri==[a+1,b+1]).all(1)).any())
    def check(p,plants=True):
        x,y,z=p.astype(float).T
        if plants:
            assert y.min()>0
            assert not mask[((z+250)*4).astype(int),((x+300)*4).astype(int)].any()
        for m in nomade['markers']:
            assert np.hypot(x-m['x'],z-m['z']).min()>=m['radius']-.002,(m['name'],len(p))
        u,w=(x+300)/6.25,(z+250)/7.8125
        col,row=u.astype(int),w.astype(int)
        a,b,c,d=[v[row+dz,col+dx,1] for dx,dz in [(0,0),(1,0),(0,1),(1,1)]]
        u-=col
        w-=row
        h=np.where(fans[row,col],np.where(u>w,a+(b-a)*u+(d-b)*w,a+(d-c)*u+(c-a)*w),
                   np.where(u+w<=1,a+(b-a)*u+(c-a)*w,d+(c-d)*(1-u)+(b-d)*(1-w)))
        assert np.max(abs(h-y))<.002,np.max(abs(h-y))
    rows=load(OUT/'objects.json')
    assert len(rows)==land['objects']
    check(np.array([row[2:5] for row in rows if not row[0].startswith('rock_')]))
    check(np.array([row[2:5] for row in rows if row[0].startswith('rock_')]),False)
    data=(OUT/'meadow.bin').read_bytes()
    count=0
    tallest=0
    for _,_,_,offset,n,total in land['cells']:
        q=np.frombuffer(zlib.decompress(data[offset:offset+n]),'<f4').reshape(total,16)
        assert np.isfinite(q).all()
        p=q[:,[3,7,11]].copy()
        p[:,1]+=.008
        check(p)
        h=(.155+1.425*q[:,14])*(.62+.38*q[:,15])
        tallest=max(tallest,float(h.max()))
        count+=total
    assert count==land['tufts'] and 1.54<tallest<=1.60
    print('PASS roots on actual terrain',len(rows),'objects,',count,'tufts. No terrestrial anchors in fresh water, sea or narrative radii. Tall grass upper envelope',round(tallest,3),'m')
    print('PASS integrity 01.7')


if __name__=='__main__':
    audit_assets()
    audit_landscape()
