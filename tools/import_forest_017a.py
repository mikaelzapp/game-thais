"""Closed local extension of the 01.7 bank. Only read ZIP members by name, never extract paths."""
if not __debug__:raise RuntimeError("Verification requires Python without -O")
from pathlib import Path,PurePosixPath
import json, io, struct, hashlib, zipfile, collections
import numpy as np
from scipy.spatial.transform import Rotation
from PIL import Image
from import_nomade_017 import FILES,RAW,ROOT,digest
DOC=ROOT/'docs/01_7a'
CONF=ROOT/'resources/nomade/forest'
OUT=ROOT/'assets/nomade/forest'
CACHE=ROOT.parent/'nomade_tools_017a'
GLBS=dict(cloud='200_year_old_oak_tree',ancient='ancient_tree',big='big_old_tree_3d_model_free',oakscan='old_oak',cave='tree_with_roots_and_cave',mighty='mighty_oak_trees',birch='five_birch_trees_pack_lowpoly_lods',oak='oak_trees_pack_17var_lods_seasons_gameready',fir='realistic_fir_trees_pack_lods_gameready',mixed='various_forest_assets_pack')
PH=['island_tree_01','island_tree_03','tree_small_02']
ORIG={k:v+'.glb' for k,v in GLBS.items()}|{k:k+'_2k.zip' for k in PH}
COPY='island_tree_03_2k (1).zip'
LOCK=CONF/'allowed_assets_017a.json'
def save(p,d):
    p.parent.mkdir(exist_ok=True,parents=True)
    p.write_bytes((json.dumps(d,ensure_ascii=False,indent=2 if p.parent!=OUT else None,allow_nan=False)+'\n').encode())
def load(p):return json.loads(p.read_bytes())
def glb(f):
    with f.open('rb') as fp:
        magic,v,size,n,tag=struct.unpack('<5I',fp.read(20))
        assert magic==0x46546c67 and v==2 and size==f.stat().st_size and tag==0x4e4f534a and n<8e6
        d=json.loads(fp.read(n))
    return d,n+28
def matrices(d):
    out={}
    def walk(i,parent):
        n=d['nodes'][i]
        if 'matrix' in n:mat=np.array(n['matrix']).reshape(4,4).T
        else:
            mat=np.eye(4)
            mat[:3,:3]=Rotation.from_quat(n.get('rotation',[0,0,0,1])).as_matrix()*n.get('scale',[1]*3)
            mat[:3,3]=n.get('translation',[0]*3)
        out[i]=parent@mat
        for c in n.get('children',[]):walk(c,out[i])
    for i in d['scenes'][d.get('scene',0)]['nodes']:walk(i,np.eye(4))
    return out

def inspect(d):
    mats=matrices(d)
    parts=[]
    for i,mat in mats.items():
        node=d['nodes'][i]
        if 'mesh' not in node:continue
        for p in d['meshes'][node['mesh']]['primitives']:
            at=p['attributes']
            a=d['accessors'][at['POSITION']]
            count=d['accessors'][p['indices']]['count'] if 'indices' in p else a['count']
            parts.append(dict(node=i,mesh=node['mesh'],name=node.get('name'),pivot=mat[:3,3].tolist(),scale=np.linalg.norm(mat[:3,:3],axis=0).tolist(),material=p.get('material'),attributes=at,local_bounds=[a.get('min'),a.get('max')],triangles=count//3 if p.get('mode',4)==4 else 0,points=count if p.get('mode',4)==0 else 0))
    return dict(parts=parts,nodes=[(n.get('name'),n.get('children',[])) for n in d['nodes']],materials=d.get('materials'),textures=d.get('textures'),images=d.get('images'),buffers=d['buffers'],extensions=d.get('extensionsRequired',[]))
def members(z):
    assert len(z.namelist())==len(set(z.namelist())) and sum(m.file_size for m in z.infolist())<3_000_000_000
    for m in z.infolist():
        p=PurePosixPath(m.filename)
        assert not p.is_absolute() and '..' not in p.parts and '\\' not in m.filename and ':' not in m.filename and m.file_size<950_000_000 and not m.flag_bits&1
    return {m.filename:[m.file_size,m.CRC] for m in z.infolist()}
def check_previous_project(expected):
    # The world editor was enabled externally during 01.7A. Require exact bytes otherwise.
    payload=(ROOT/'project.godot').read_bytes()
    if hashlib.sha256(payload).hexdigest()==expected:return
    addon=b'[editor_plugins]\n\nenabled=PackedStringArray("res://addons/thais_world_editor/plugin.cfg")\n\n'
    assert hashlib.sha256(payload.replace(addon,b'',1)).hexdigest()==expected,'project.godot'
    print('External project delta confirmed: Thais World editor enabled')

def audit():
    old=load(CONF.parent/'reborn/allowed_assets_017.json')
    names=set(ORIG.values())|set(FILES)|{COPY}
    hashes={k:digest(RAW/k) for k in sorted(names)}
    assert all(hashes[n]==h for n,h in old['sources'].items())
    print('Island 03 archive hashes',hashes[COPY],hashes[ORIG[PH[1]]])
    doc={}
    for name in hashes:
        path=RAW/name
        row=doc[name]=dict(bytes=path.stat().st_size,sha256=hashes[name])
        if name.endswith('.glb'):
            d,_=glb(path)
            row['source']=d['asset']['extras']
            assert 'CC-BY-4.0' in row['source']['license'] and row['source']['source'].startswith('https://sketchfab.com/3d-models/')
            assert all('uri' not in im for im in d.get('images',[])+d['buffers'])
            row.update(inspect(d))
        else:
            with zipfile.ZipFile(path) as z:
                row['entries']=members(z)
                for entry in row['entries']:
                    if entry.endswith('.gltf'):
                        d=json.loads(z.read(entry))
                        row.update(inspect(d))
                        row['absent']=[a['uri'] for a in d['images']+d['buffers'] if a['uri'] not in row['entries']]
        print(name,sum(p['triangles'] for p in row.get('parts',[])),sum(p['points'] for p in row.get('parts',[])),flush=True)
    for name in (COPY,ORIG[PH[1]]):
        with zipfile.ZipFile(RAW/name) as z:
            hashes_in={}
            for k in z.namelist():
                with z.open(k) as stream:hashes_in[k]=hashlib.file_digest(stream,'sha256').hexdigest()
            doc[name]['member_sha256']=hashes_in
    assert doc[COPY]['member_sha256']==doc[ORIG[PH[1]]]['member_sha256']
    a,b=[doc['rock_moss_set_01_2k'+x+'.zip']['entries'] for x in ['','.blend']]
    assert len(a.keys()&b.keys())==3 and all(a[k]==b[k] for k in a.keys()&b.keys())
    policy=dict(version='01.7A',island='nomade',inherits=digest(CONF.parent/'reborn/allowed_assets_017.json'),files=hashes,sources=ORIG,duplicates={COPY:ORIG[PH[1]]})
    if LOCK.exists():assert load(LOCK)==policy,'source lock mismatch'
    else:save(LOCK,policy)
    save(DOC/'inventory.json',doc)
    objs=load(OUT.parent/'reborn/objects.json')[:1271]
    assert all(x[0] in ('pine_tree_01','fir_tree_01','fir_sapling_medium','pine_sapling_small') for x in objs)
    files=[p for parent in [ROOT/'generated',OUT.parent/'reborn'] for p in parent.rglob('*') if p.is_file()]+[ROOT/'project.godot']
    before=dict(version='01.7 CP06',unique=len(objs),species=dict(collections.Counter(x[0] for x in objs)),cells_50m=dict(collections.Counter(f'{int(x[2]//50)},{int(x[4]//50)}' for x in objs)),sha256={p.relative_to(ROOT).as_posix():digest(p) for p in files},photos='docs/screenshots/01_7/reborn',benchmark='docs/01_7/reborn.jsonl')
    if not (DOC/'baseline.json').exists():save(DOC/'baseline.json',before)
    else:
        reference=load(DOC/'baseline.json')
        check_previous_project(reference['sha256'].pop('project.godot'))
        before['sha256'].pop('project.godot')
        assert reference==before
    print('PASS audit',len(doc),sum(a['bytes'] for a in doc.values()),before['species'])

class Source:
    def __init__(self,key):
        self.key=key
        path=RAW/ORIG[key]
        assert digest(path)==load(LOCK)['files'][path.name]
        if key in PH:
            self.z=zipfile.ZipFile(path)
            members(self.z)
            self.d=json.loads(self.z.read(key+'_2k.gltf'))
            self.buf=self.z.read(self.d['buffers'][0]['uri'])
        else:
            self.d,start=glb(path)
            self.buf=np.memmap(path,dtype='u1',mode='r',offset=start)
        self.world=matrices(self.d)
    def get(self,i):
        a=self.d['accessors'][i]
        v=self.d['bufferViews'][a['bufferView']]
        n={'SCALAR':1,'VEC3':3,'VEC2':2,'VEC4':4}[a['type']]
        t=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
        return np.ndarray((a['count'],n),dtype=t,buffer=self.buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',n*t.itemsize),t.itemsize))
    def parts(self,root=0):
        node=self.d['nodes'][root]
        mat=self.world[root]
        if 'mesh' in node:
            for p in self.d['meshes'][node['mesh']]['primitives']:
                a=p['attributes']
                if p.get('mode',4)!=4:continue
                v=self.get(a['POSITION'])@mat[:3,:3].T+mat[:3,3]
                f=self.get(p['indices']).reshape(-1,3)
                if np.linalg.det(mat[:3,:3])<0:f=f[:,::-1]
                uv=self.get(a['TEXCOORD_0'])
                yield p['material'],v.astype('f'),f.astype('i'),uv
        for c in node.get('children',[]):yield from self.parts(c)
    def image(self,index):
        m=self.d['images'][self.d['textures'][index]['source']]
        view=self.d['bufferViews'][m['bufferView']]
        s=view.get('byteOffset',0)
        return Image.open(io.BytesIO(self.buf[s:s+view['byteLength']]))
def inspect_unlisted():
    """Separate, read-only inventory. Never authorize new inputs or expand an archive."""
    locked=set(load(LOCK)['files'])
    report={}
    for f in sorted(RAW.iterdir()):
        if f.name in locked or f.suffix.lower() not in ('.glb','.zip'):continue
        if f.is_symlink() or not f.is_file() or f.resolve().parent!=RAW.resolve():continue
        item=dict(bytes=f.stat().st_size,sha256=digest(f))
        report[f.name]=item
        try:
            if f.suffix.lower()=='.glb':
                scene,_=glb(f)
                item['metadata']=scene['asset'].get('extras',{})
                item['scene']=inspect(scene)
            else:
                with zipfile.ZipFile(f) as z:
                    item['entries']=members(z)
                    item['scenes']={}
                    for m in z.infolist():
                        if m.filename.lower().endswith('.gltf') and m.file_size<8_000_000:
                            item['scenes'][m.filename]=inspect(json.loads(z.read(m)))
        except (ValueError,KeyError,IndexError,RecursionError,AssertionError,struct.error,zipfile.BadZipFile) as exc:
            item['review']=type(exc).__name__
    save(DOC/'unlisted.json',dict(status='excluded, metadata only, no import or license clearance',files=report))
    print('Unlisted, excluded from 01.7A:',len(report),'bytes:',sum(r['bytes'] for r in report.values()),'review:',[n for n,r in report.items() if 'review' in r])

if __name__=='__main__':
    import argparse
    parser=argparse.ArgumentParser()
    parser.add_argument('--unlisted',action='store_true',help='Inspect additional local archives only, outside the approved set')
    if parser.parse_args().unlisted:inspect_unlisted()
    else:audit()
