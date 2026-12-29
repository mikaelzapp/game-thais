#!/usr/bin/env python3
"""Prepare the three user-provided 1K ambientCG archives without network access."""
from pathlib import Path
import argparse, json, shutil, tempfile, zipfile, os
import import_ambientcg as acg
from datetime import datetime, timezone
SLOTS={'dry':'Ground078','forest':'Ground078','grass':'Grass004','pebbles':'Ground110','wet':'Ground110'}
def run(folder):
    acg.ROOT.mkdir(parents=True,exist_ok=True)
    lock=acg.ROOT/'.import.lock'
    fd=os.open(lock,os.O_CREAT|os.O_EXCL|os.O_WRONLY)
    with os.fdopen(fd,'w') as f: f.write(str(os.getpid()))
    try:
        layers={}
        for slot,aid in SLOTS.items():
            origin=folder/(aid+'_1K-JPG.zip'); digest=acg.sha(origin)
            source=acg.ROOT/'source_cache'/aid/('local-'+digest[:16]); source.parent.mkdir(parents=True,exist_ok=True)
            library=acg.ROOT/'library'/aid/('local1k-'+digest[:16]); library.parent.mkdir(parents=True,exist_ok=True)
            if not source.exists():
                with tempfile.TemporaryDirectory(dir=acg.ROOT) as td:
                    stage=Path(td)/'source';stage.mkdir(); shutil.copyfile(origin,stage/'source.zip')
                    raw=Path(td)/'raw';raw.mkdir(); acg.extract(stage/'source.zip',raw)
                    (stage/'.gdignore').touch()
                    rec={'asset_id':aid,'origin':'ZIP fornecido pelo usuário; sem download pela API','source_url':'https://ambientcg.com/a/'+aid,'license':'CC0-1.0','license_url':acg.LICENSE,'archive_sha256':digest,'supplier_sha256':None,'source_resolution':'1K','imported_at':datetime.now(timezone.utc).isoformat(),'files':{p.relative_to(stage).as_posix():acg.sha(p) for p in stage.rglob('*') if p.is_file()}}
                    acg.json_write(stage/'receipt.json',rec);stage.rename(source)
            if not acg.cache_valid(source): raise ValueError('Cache de origem inválido: '+str(source))
            if not library.exists():
                with tempfile.TemporaryDirectory(dir=acg.ROOT) as td:
                    stage=Path(td)/'asset';stage.mkdir();raw=Path(td)/'raw';raw.mkdir();acg.extract(source/'source.zip',raw)
                    conversion=acg.pack(raw,stage/'godot',1024,1024)
                    # All five maps required for these provided archives.
                    if conversion['neutral_defaults']: raise ValueError('Mapa ausente: '+aid)
                    # Reuse existing standard material convention for optional previews.
                    prefix='res://'+(library/'godot').relative_to(acg.PROJECT).as_posix()+'/'
                    lines=['[gd_resource type="StandardMaterial3D" load_steps=5 format=3]','']
                    for i,k in enumerate(['albedo','normal_gl','roughness','ao'],1): lines.append(f'[ext_resource type="Texture2D" path="{prefix}{k}.png" id="{i}"]')
                    lines+=['','[resource]','albedo_texture = ExtResource("1")','normal_enabled = true','normal_texture = ExtResource("2")','roughness_texture = ExtResource("3")','roughness_texture_channel = 0','ao_enabled = true','ao_texture = ExtResource("4")','ao_texture_channel = 0']
                    (stage/'godot'/'preview.tres').write_text('\n'.join(lines)+'\n',encoding='utf-8')
                    meta=json.loads((source/'receipt.json').read_text());meta.update({'runtime_size':1024,'conversion':conversion,'source_receipt':(source/'receipt.json').relative_to(acg.PROJECT).as_posix(),'files':{p.relative_to(stage).as_posix():acg.sha(p) for p in stage.rglob('*') if p.is_file()}})
                    acg.json_write(stage/'receipt.json',meta);stage.rename(library)
            if not acg.cache_valid(library): raise ValueError('Cache PBR inválido: '+str(library))
            rel=(library/'godot').relative_to(acg.PROJECT).as_posix();meta=json.loads((library/'receipt.json').read_text())
            layers[slot]={'asset_id':aid,'ah':rel+'/ah.png','nra':rel+'/nra.png','receipt':(library/'receipt.json').relative_to(acg.PROJECT).as_posix(),'ah_sha256':meta['files']['godot/ah.png'],'nra_sha256':meta['files']['godot/nra.png']}
            print('PASS',slot,aid,flush=True)
        acg.json_write(acg.ROOT/'active.json',{'schema':1,'island':'nomade','enabled':True,'partial':True,'runtime_size':1024,'source_resolution':'1K','layers':layers})
        acg.verify_profile()
    finally: lock.unlink(missing_ok=True)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('folder',type=Path);run(p.parse_args().folder)
