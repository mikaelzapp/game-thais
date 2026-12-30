"""01.7 offline inventory and selective staging. Run without flags for a read-only source audit."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import re
from zipfile import ZipFile
from PIL import Image
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT/'novos_assets'
CACHE = ROOT.parent/'nomade_tools_017/cache'
OUT = ROOT/'assets/nomade/reborn'
CONF = ROOT/'resources/nomade/reborn'
LOG = ROOT/'docs/01_7'
IDS = dict(fir_sapling_medium='tree', pine_sapling_small='tree', shrub_03='plant',
           weed_plant_02='plant', rock_07='rock', rock_moss_set_01='rock', rock_moss_set_02='rock',
           leafy_grass='surface', lichen_rock='surface', mossy_rock='surface')
FILES = {key+'_2k'+('.blend' if key=='rock_moss_set_02' else '')+'.zip':key for key in IDS}
ALT = 'rock_moss_set_01_2k.blend.zip'
FILES[ALT]='rock_moss_set_01'
BASE = ROOT/'resources/nomade/allowed_assets.json'


def digest(p):
    with p.open('rb') as f:
        return hashlib.file_digest(f,'sha256').hexdigest()


def save(path, doc):
    data=(json.dumps(doc,indent=2,ensure_ascii=False)+'\n').encode()
    if path.exists() and path.read_bytes()==data:
        return
    temp=path.with_suffix(path.suffix+'.partial')
    temp.write_bytes(data)
    temp.replace(path)


def inspect(path, aid):
    with ZipFile(path) as z:
        infos=z.infolist()
        if not 1<=len(infos)<=80 or sum(m.file_size for m in infos)>900_000_000:
            raise ValueError(path.name)
        files={}
        for m in infos:
            k=m.orig_filename
            if (k!=m.filename or not re.fullmatch(r'(textures/)?'+aid+r'(?:_[A-Za-z0-9_]+)?\.(?:blend|gltf|glb|bin|png|jpg|exr|fbx|obj|usdc|mtlx)',k)
                    or k.lower() in files or m.flag_bits & 1 or m.file_size>420_000_000 or
                    (m.external_attr>>16)&0o170000==0o120000):
                raise ValueError(k)
            files[k.lower()]={'size':m.file_size,'crc':f'{m.CRC:08x}'}
        g=aid+'_2k.gltf'
        doc=json.loads(z.read(g)) if g in files else {}
        refs=[s['uri'] for s in doc.get('buffers',[])+doc.get('images',[])]
        missing=[s for s in refs if s not in files]
        for r in missing:
            if not r.endswith(('_nor_gl_2k.jpg','_rough_2k.jpg')) or r[:-3]+'png' not in files:
                raise ValueError(r)
        if doc and (len(doc['buffers'])!=1 or doc['buffers'][0]['uri']!=aid+'.bin'
                    or doc['buffers'][0]['byteLength']!=files[aid+'.bin']['size']):
            raise ValueError(g)
        if path.name!=ALT and not doc:
            raise ValueError(g)
        variants=[node['name'] for node in doc.get('nodes',[]) if 'mesh' in node]
        if (IDS[aid]=='surface')!=(variants==['sphere_gltf']):
            raise ValueError(variants)
        tags={'diff':'albedo','nor_gl':'normal OpenGL','nor_dx':'normal DirectX','rough':'roughness',
              'alpha':'opacity','mask':'mask','ao':'ambient occlusion','arm':'AO + roughness + metallic','disp':'displacement'}
        maps={k:[file for file in files if '_'+s+'_2k.' in file] for s,k in tags.items()}
        return dict(id=aid,archive=path.name,bytes=path.stat().st_size,sha256=digest(path),files=files,
                    maps=maps,variants=variants,materials=[m['name'] for m in doc.get('materials',[])],
                    gltf_dependencies=refs,replace_with_png=missing,selected=path.name!=ALT)


def audit():
    if not (RAW/'.gdignore').exists() or {p.name for p in RAW.glob('*.zip')}!=set(FILES):
        raise ValueError('Unexpected archive inventory')
    LOG.mkdir(parents=True,exist_ok=True)
    CONF.mkdir(parents=True,exist_ok=True)
    rows=[inspect(RAW/name,aid) for name,aid in sorted(FILES.items())]
    lock=CONF/'allowed_assets_017.json'
    baseline=[e['id'] for e in json.loads(BASE.read_text(encoding='utf8'))['assets']]
    assert len(set(baseline))==17 and set(baseline).isdisjoint(IDS)
    policy=dict(version='01.7',island='nomade',base_sha256=digest(BASE),inherited=baseline,
                additional=IDS,sources={r['archive']:r['sha256'] for r in rows})
    if lock.exists() and json.loads(lock.read_text(encoding='utf8'))!=policy:
        raise ValueError('Source changed. Review the inventory before versioning a new lock.')
    save(lock,policy)
    pair=[r for r in rows if r['id']=='rock_moss_set_01']
    common=pair[0]['files'].keys() & pair[1]['files'].keys()
    comparison={k:pair[0]['files'][k]==pair[1]['files'][k] for k in sorted(common)}
    save(LOG/'inventory.json',dict(archives=rows,same_size_and_crc=comparison,
         choice='rock_moss_set_01_2k.zip contains six meshes and the full map set. Use PNG normals and ARM.'))
    print('PASS audit',len(rows),'ZIPs',sum(r['bytes'] for r in rows),'bytes',len(IDS),'IDs',comparison,flush=True)
    return rows


def stage(row):
    aid=row['id']
    cache=CACHE/aid
    cache.mkdir(parents=True,exist_ok=True)
    dest=OUT/aid
    dest.mkdir(parents=True,exist_ok=True)
    role=IDS[aid]
    size=2048 if role in ('surface','rock') or aid=='fir_sapling_medium' else 1024
    previous=json.loads((cache/'maps.json').read_text()) if (cache/'maps.json').exists() else {}
    with ZipFile(RAW/row['archive']) as z:
        if role!='surface':
            for f in [aid+'_2k.gltf',aid+'.bin']:
                target=cache/f
                raw=z.read(f)
                if not target.exists() or target.read_bytes()!=raw:
                    target.write_bytes(raw)
        names=sorted({k.split('/')[-1].split('_diff_2k')[0] for k in z.namelist() if '_diff_2k.' in k})
        maps={}
        for name in names:
            def read(channel):
                for ext in ['png','jpg']:
                    path=f'textures/{name}_{channel}_2k.{ext}'
                    if path in z.namelist():
                        with Image.open(io.BytesIO(z.read(path))) as image:
                            if max(image.size)!=2048 or min(image.size)<512:
                                raise ValueError((path,image.size))
                            if image.mode.startswith('I;16'):
                                image=Image.fromarray(np.rint(np.asarray(image)/257).astype('uint8'))
                            im=image.convert('RGB')
                            if size<2048:
                                im=im.resize(tuple(round(x*size/2048) for x in im.size),Image.Resampling.LANCZOS)
                            return im
                raise ValueError((name,channel))
            color=read('diff')
            if any(f'textures/{name}_alpha_' in k for k in z.namelist()):
                alpha=read('alpha').getchannel(0)
                if alpha.getextrema()!=(0,255):
                    raise ValueError('alpha '+name)
                color.putalpha(alpha)
            normal=read('nor_gl')
            orm=read('arm')
            if not (color.size==normal.size==orm.size):
                raise ValueError(name)
            if role=='surface':
                color.putalpha(read('disp').getchannel(0))
                normal=Image.merge('RGBA',(normal.getchannel(0),normal.getchannel(1),orm.getchannel(1),orm.getchannel(0)))
                assets={'color':color,'nra':normal}
            else:
                assets={'color':color,'normal':normal,'orm':orm}
            for suffix,im in assets.items():
                p=dest/(name+'_'+suffix+'.png')
                buf=io.BytesIO()
                im.save(buf,format='PNG',compress_level=2)
                data=buf.getvalue()
                if not p.exists() or p.read_bytes()!=data:
                    if p.exists() and previous.get(p.name,{}).get('sha256')!=digest(p):
                        raise ValueError('Map changed '+str(p))
                    p.write_bytes(data)
                maps[p.name]=dict(sha256=digest(p),size=im.size)
    save(cache/'maps.json',maps)
    print('PASS stage',aid,len(maps),size,flush=True)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--stage',action='store_true')
    p.add_argument('--only',nargs='+',choices=IDS)
    args=p.parse_args()
    rows=audit()
    if args.stage:
        for row in rows:
            if row['selected'] and (not args.only or row['id'] in args.only):
                stage(row)
