"""Inventory the original scenes with Blender's library reader. Never execute embedded scripts."""
from pathlib import Path
import hashlib
import json
import re
import tempfile
from zipfile import ZipFile
import bpy

root=Path(__file__).resolve().parents[1]
conf=root/'resources/nomade/reborn'
policy=json.loads((conf/'allowed_assets_017.json').read_text())
out={}
hashes={}
for archive,wanted in policy['sources'].items():
    src=root/'novos_assets'/archive
    with src.open('rb') as file:
        if hashlib.file_digest(file,'sha256').hexdigest()!=wanted:raise ValueError(archive)
    aid=archive.split('_2k')[0]
    with ZipFile(src) as z,tempfile.TemporaryDirectory() as work:
        names=z.namelist()
        raw=z.read(aid+'_2k.blend')
        h=hashlib.sha256(raw).hexdigest()
        if h in hashes:
            out[archive]=dict(identical_blend=hashes[h],sha256=h)
            print('Same Blend',archive,hashes[h])
            continue
        hashes[h]=archive
        local=Path(work)/(aid+'_2k.blend')
        local.write_bytes(raw)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        with bpy.data.libraries.load(str(local),link=False) as (meta,data):
            objects=sorted(meta.objects)
            mats=sorted(meta.materials)
            data.images=list(meta.images)
        images=[]
        for im in data.images:
            if not im:continue
            name=im.filepath.replace('\\','/').split('/')[-1]
            if not name:continue
            images.append(dict(file=name,packed=bool(im.packed_file),
                               in_archive=any(p.split('/')[-1]==name for p in names)))
        aux={}
        for file in names:
            if not file.endswith(('.fbx','.mtlx','.usdc')):continue
            strings=set(re.findall(rb'[\w\-]+\.(?:png|jpg|exr|tif|jpeg)',z.read(file),re.I))
            aux[file]=sorted(s.decode('ascii') for s in strings)
        out[archive]=dict(objects=objects,materials=mats,images=images,auxiliary_texture_strings=aux,sha256=h)
        missing=[x['file'] for x in images if not (x['packed'] or x['in_archive'])]
        print('PASS',archive,len(objects),'objects',len(images),'maps, external missing',missing)
(root/'docs/01_7/blender_inventory.json').write_text(json.dumps(out,indent=2)+'\n')
print('PASS',len(out),'archives',len(hashes),'unique Blend scenes')