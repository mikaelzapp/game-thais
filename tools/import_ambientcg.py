#!/usr/bin/env python3
"""Nômade-only ambientCG v2 importer. No network or project writes on module import."""
from __future__ import annotations
import argparse, hashlib, json, os, re, shutil, stat, sys, tempfile, time, zipfile
from pathlib import Path, PurePosixPath
from urllib.parse import urlencode, urlparse, parse_qs, unquote
from urllib.request import Request, build_opener, HTTPRedirectHandler
from urllib.error import HTTPError, URLError
from datetime import datetime, timezone

PROJECT = Path(__file__).resolve().parents[1]
ROOT = PROJECT / 'assets/nomade/ambientcg'
SELECTION = PROJECT / 'resources/nomade/ambientcg_selection.json'
API = 'https://ambientcg.com/api/v2/full_json'
LICENSE = 'https://docs.ambientcg.com/license/'
SLOTS = frozenset('dry wet forest grass moss roots pebbles litter sand_dry sand_wet rock moss_rock mud bark'.split())
MAX_ZIP = 1024**3
MAX_EXPANDED = 3*1024**3
MAX_ENTRY = 512*1024**2
IMAGE_EXTS = {'.png','.jpg','.jpeg','.tif','.tiff'}
SAFE_EXTS = IMAGE_EXTS | {'.txt','.pdf','.mtlx','.json','.obj','.mtl','.fbx','.gltf','.glb','.bin','.blend','.exr','.webp','.usdc','.usda','.usd'}
ID = re.compile(r'[A-Za-z0-9]{1,64}\Z')

def sha(p):
    with p.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()

def json_write(p, data):
    p.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix='.tmp-',dir=p.parent)
    try:
        with os.fdopen(fd,'w',encoding='utf-8') as f:
            json.dump(data,f,indent=2,ensure_ascii=False,sort_keys=True); f.write('\n'); f.flush(); os.fsync(f.fileno())
        os.replace(tmp,p)
    finally:
        if os.path.exists(tmp): os.unlink(tmp)

def safe_url(url):
    u = urlparse(url)
    if u.scheme != 'https' or u.username or u.password or u.port not in (None,443) or not (u.hostname in {'ambientcg.com','www.ambientcg.com','acg-download.struffelproductions.com'} or (u.hostname or '').endswith('.ambientcg.com')):
        raise ValueError(f'URL fora da lista autorizada: {url}')
    return url

class SafeRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        safe_url(newurl)
        return super().redirect_request(req,fp,code,msg,headers,newurl)

OPENER = build_opener(SafeRedirect())
def request(url):
    return OPENER.open(Request(safe_url(url),headers={'User-Agent':'ProjetoThais-ambientCG/1.0 (personal game development)','Accept':'*/*'}),timeout=40)

def retry(fn):
    for i in range(3):
        try: return fn()
        except HTTPError as e:
            if e.code not in (429,500,502,503,504) or i==2: raise
            raw=e.headers.get('Retry-After',''); wait=min(60,int(raw)) if raw.isdecimal() else 2**(i+1)
        except (URLError,TimeoutError,ConnectionError):
            if i==2: raise
            wait=2**(i+1)
        time.sleep(wait)

def api(**params):
    def get():
        with request(API+'?'+urlencode(params)) as r:
            data=r.read(16*1024**2+1)
            if len(data)>16*1024**2: raise ValueError('Resposta API acima do limite')
            return json.loads(data)
    result=retry(get)
    rows=result.get('foundAssets')
    if not isinstance(rows,list): raise ValueError('Formato inesperado da API v2: foundAssets ausente')
    return rows

def download_rows(obj):
    if isinstance(obj,dict):
        if isinstance(obj.get('downloadLink'),str): yield obj
        for value in obj.values(): yield from download_rows(value)
    elif isinstance(obj,list):
        for value in obj: yield from download_rows(value)

def filename(row):
    u=urlparse(row['downloadLink'])
    name=row.get('fileName') or row.get('downloadFileName') or parse_qs(u.query).get('file',[''])[0] or unquote(u.path.rsplit('/',1)[-1])
    if not isinstance(name,str) or not re.fullmatch(r'[A-Za-z0-9_.-]+',name): raise ValueError('Nome de download inválido')
    return name

def choose(asset, resolution, model=False, variant=None):
    candidates=[]
    for row in download_rows(asset.get('downloadFolders',asset)):
        try: name=filename(row)
        except ValueError: continue
        attr=str(row.get('attribute',row.get('downloadAttribute',''))).upper()
        text=(name+' '+attr+' '+str(row.get('zipContent',''))).upper()
        if not name.lower().endswith('.zip'): continue
        if model:
            if variant and variant.upper()!=attr and variant.lower()!=name.lower(): continue
            if not variant and not any(x in text for x in ('GLTF','GLB','FBX','OBJ','BLEND')): continue
            score=(0 if 'GLTF' in text or 'GLB' in text else 1 if 'FBX' in text else 2,0 if resolution in text else 1)
        else:
            if not re.search(r'(?<![0-9])'+resolution+r'\s*[-_ ]?\s*(PNG|JPG|JPEG)',(name+' '+attr).upper()): continue
            score=(0 if 'PNG' in (name+' '+attr).upper() else 1,)
        candidates.append((score,name,row))
    if not candidates: raise ValueError(f"{asset.get('assetId')}: pacote {resolution} compatível não encontrado")
    return sorted(candidates,key=lambda x:(x[0],x[1]))[0][2]

def download(row, dest):
    url=safe_url(row['downloadLink']); advertised=row.get('size')
    expected=int(advertised) if str(advertised).isdigit() else None
    if expected and expected>MAX_ZIP: raise ValueError('Download acima do limite')
    def one():
        with request(url) as r, dest.open('wb') as f:
            size=0
            while b:=r.read(1024*1024):
                size+=len(b)
                if size>MAX_ZIP: raise ValueError('Download acima do limite')
                f.write(b)
        if expected is not None and size!=expected: raise ValueError(f'Tamanho divergente: {size} != {expected}')
    retry(one)
    h=sha(dest)
    declared=row.get('sha256') or row.get('sha256Hash')
    if declared and h.lower()!=str(declared).lower(): raise ValueError('SHA-256 divergente do fornecedor')
    if not zipfile.is_zipfile(dest): raise ValueError('Resposta não é ZIP')
    return h

def extract(zpath, target):
    """Reject traversal, symlinks, Windows reserved paths, collisions and zip bombs."""
    with zipfile.ZipFile(zpath) as z:
        entries=z.infolist(); total=sum(i.file_size for i in entries)
        if len(entries)>4096 or total>MAX_EXPANDED: raise ValueError('ZIP acima do limite')
        seen=set()
        for info in entries:
            n=info.orig_filename
            if n!=info.filename: raise ValueError('Nome ZIP normalizado pelo sistema')
            path=PurePosixPath(n)
            if any(x in ('.','..','') for x in n.rstrip('/').split('/')): raise ValueError('Caminho ZIP inseguro: '+n)
            if '\\' in n or path.is_absolute() or not path.parts or any(x in ('.','..') or ':' in x or x.rstrip(' .')!=x or re.fullmatch(r'(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\..*)?',x,re.I) or any(ord(c)<32 for c in x) for x in path.parts): raise ValueError('Caminho ZIP inseguro: '+n)
            if stat.S_ISLNK(info.external_attr>>16) or info.flag_bits&1: raise ValueError('Link ou ZIP criptografado')
            key=str(path).casefold()
            if key in seen: raise ValueError('Caminho ZIP duplicado')
            seen.add(key)
            if info.file_size>MAX_ENTRY or (info.file_size>1024**2 and info.file_size>max(1,info.compress_size)*2000): raise ValueError('Entrada ZIP acima do limite')
            if info.is_dir(): continue
            if path.suffix.lower() not in SAFE_EXTS: continue
            out=target.joinpath(*path.parts); out.parent.mkdir(parents=True,exist_ok=True)
            with z.open(info) as src, out.open('xb') as dst: shutil.copyfileobj(src,dst,1024*1024)
        bad=z.testzip()
        if bad: raise ValueError('CRC ZIP inválido: '+bad)

def find_maps(raw):
    aliases={'albedo':('color','albedo','basecolor'),'normal_gl':('normalgl',),'roughness':('roughness',),'ao':('ambientocclusion','ao'),'height':('displacement','height'),'opacity':('opacity','alpha'),'metalness':('metalness','metallic')}
    found={}
    for path in sorted(raw.rglob('*')):
        if not path.is_file() or path.suffix.lower() not in IMAGE_EXTS: continue
        name=path.stem.lower()
        for k, tokens in aliases.items():
            if any(re.search(r'(?:^|[_-])'+t+r'$',name) for t in tokens):
                if k in found: raise ValueError('Mais de um mapa '+k+'; selecione pacote inequívoco')
                found[k]=path
    return found

def pack(raw, out, size, source_size=None):
    from PIL import Image
    import numpy as np
    maps=find_maps(raw)
    for required in ('albedo','normal_gl','roughness'):
        if required not in maps: raise ValueError('Mapa obrigatório ausente: '+required)
    out.mkdir(parents=True,exist_ok=True)
    dimensions={}
    def read(k, rgb=False, default=255):
        if k not in maps: return Image.new('RGB' if rgb else 'L',(size,size), (default,)*3 if rgb else default)
        with Image.open(maps[k]) as im:
            w,h=im.size; longest=max(w,h); shortest=min(w,h)
            if longest>8192 or longest<size or shortest<1 or longest%shortest or longest//shortest>8 or (source_size is not None and longest!=source_size): raise ValueError(f'{k}: dimensão incompatível {im.size}')
            dimensions[k]=[w,h]
            if len({tuple(v) for v in dimensions.values()})>1: raise ValueError('Mapas PBR com dimensões diferentes')
            if not rgb and (im.mode.startswith('I') or im.mode=='F'):
                a=np.asarray(im,dtype=np.float32)
                # PNG displacement often 16-bit. Do not clip to 255 via Pillow convert(L).
                if im.mode.startswith('I;16') or a.max()>255: a=a/65535.*255.
                im=Image.fromarray(np.uint8(np.clip(a,0,255)))
            else: im=im.convert('RGB' if rgb else 'L')
            if w!=h:
                # Repeat along the short axis, retaining original texel aspect ratio.
                square=Image.new(im.mode,(longest,longest))
                for y in range(0,longest,h):
                    for x in range(0,longest,w): square.paste(im,(x,y))
                im=square
            return im.resize((size,size),Image.Resampling.LANCZOS)
    color=read('albedo',True); normal=read('normal_gl',True)
    n=np.asarray(normal,dtype=np.float32)/127.5-1.; n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-5)
    normal=Image.fromarray(np.uint8(np.clip(np.rint((n+1)*127.5),0,255)))
    height=read('height',default=128); ao=read('ao'); rough=read('roughness')
    # Alpha is packed data, not transparency. Avoid zero-alpha edge correction in texture imports.
    height=height.point(lambda x:max(x,1)); ao=ao.point(lambda x:max(x,1))
    Image.merge('RGBA',(*color.split(),height)).save(out/'ah.png')
    # The terrain shader uses positive V as +world Z (image row direction).
    # Convert OpenGL tangent +Y (up in the image) to this planar convention.
    from PIL import ImageOps
    red,green,_=normal.split()
    Image.merge('RGBA',(red,ImageOps.invert(green),rough,ao)).save(out/'nra.png')
    # Preserve standard texture files as well, for standalone Godot materials/foliage review.
    for key,im in [('albedo',color),('normal_gl',normal),('roughness',rough),('ao',ao),('height',height)]: im.save(out/(key+'.png'))
    if 'opacity' in maps:
        opacity=read('opacity'); opacity.save(out/'opacity.png')
        Image.merge('RGBA',(*color.split(),opacity)).save(out/'albedo_opacity.png')
    if 'metalness' in maps: read('metalness').save(out/'metalness.png')
    # Standalone preview, no displacement of actual terrain.
    return {'maps':{k:str(v.relative_to(raw)) for k,v in maps.items()},'neutral_defaults':[k for k in ('ao','height') if k not in maps],'source_dimensions':dimensions,'rectangular_policy':'tile shorter axis without stretching'}

def cache_valid(folder):
    try:
        m=json.loads((folder/'receipt.json').read_text(encoding='utf-8'))
        return bool(m['files']) and all(not Path(p).is_absolute() and (folder/p).resolve().is_relative_to(folder.resolve()) and (folder/p).is_file() and sha(folder/p)==h for p,h in m['files'].items())
    except (OSError,ValueError,KeyError,TypeError): return False

def source_cache(asset, row, resolution):
    aid=asset['assetId']; name=filename(row)
    key=hashlib.sha256((aid+'|'+name+'|'+str(row.get('size'))+'|'+str(row.get('sha256') or row.get('sha256Hash'))).encode()).hexdigest()[:20]
    base=ROOT/'source_cache'/aid/key
    if cache_valid(base):
        print('CACHE FONTE',aid,flush=True)
        return base,json.loads((base/'receipt.json').read_text(encoding='utf-8'))
    if base.exists(): raise ValueError(f'Cache corrompido: {base}; mova a pasta após backup')
    base.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.acg-',dir=ROOT) as tmp:
        stage=Path(tmp)/'source'; stage.mkdir(); archive=stage/'source.zip'
        digest=download(row,archive); raw=stage/'raw'; raw.mkdir(); extract(archive,raw)
        (stage/'.gdignore').touch()
        receipt={'asset_id':aid,'display_name':asset.get('displayName',aid),'creator':asset.get('author') or asset.get('creator') or 'ambientCG (autor individual não informado pela API)','source_url':'https://ambientcg.com/a/'+aid,'license':'CC0-1.0','license_url':LICENSE,'download_url':row['downloadLink'],'archive_sha256':digest,'supplier_sha256':row.get('sha256') or row.get('sha256Hash'),'downloaded_at':datetime.now(timezone.utc).isoformat(),'requested_resolution':resolution,'download_attribute':row.get('attribute',name),'files':{p.relative_to(stage).as_posix():sha(p) for p in stage.rglob('*') if p.is_file()}}
        json_write(stage/'receipt.json',receipt); stage.rename(base)
    print('BAIXADO',aid,flush=True); return base,receipt

def acquire(asset, resolution, size, model=False, variant=None):
    aid=asset['assetId']
    if not ID.fullmatch(aid): raise ValueError('ID inválido')
    row=choose(asset,resolution,model,variant)
    source, receipt=source_cache(asset,row,resolution)
    if model:
        print('MODELO PARA REVISAO',source/'raw',flush=True); return source,receipt
    key=hashlib.sha256((receipt['archive_sha256']+'|'+str(size)+'|pack-v2').encode()).hexdigest()[:20]
    base=ROOT/'library'/aid/key
    if cache_valid(base):
        print('CACHE PBR',aid,flush=True); return base,json.loads((base/'receipt.json').read_text(encoding='utf-8'))
    if base.exists(): raise ValueError(f'Cache corrompido: {base}; mova a pasta após backup')
    base.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.acg-',dir=ROOT) as tmp:
        stage=Path(tmp)/'asset'; stage.mkdir()
        converted=pack(source/'raw',stage/'godot',size,int(resolution[0])*1024)
        # A standalone Godot material for preview, separate from the packed terrain shader.
        prefix='res://'+(base/'godot').relative_to(PROJECT).as_posix()+'/'
        keys=['albedo','normal_gl','roughness','ao']
        lines=['[gd_resource type="StandardMaterial3D" load_steps=5 format=3]','']
        if 'opacity' in converted['maps']: keys[0]='albedo_opacity'
        for i,k in enumerate(keys,1): lines.append(f'[ext_resource type="Texture2D" path="{prefix}{k}.png" id="{i}"]')
        lines+=['','[resource]','albedo_texture = ExtResource("1")','normal_enabled = true','normal_texture = ExtResource("2")','roughness_texture = ExtResource("3")','roughness_texture_channel = 0','ao_enabled = true','ao_texture = ExtResource("4")','ao_texture_channel = 0']
        if 'opacity' in converted['maps']: lines+=['transparency = 2','alpha_scissor_threshold = 0.45']
        (stage/'godot'/'preview.tres').write_text('\n'.join(lines)+'\n',encoding='utf-8')
        meta={k:v for k,v in receipt.items() if k!='files'}
        meta.update({'runtime_size':size,'model_review_only':False,'source_receipt':(source/'receipt.json').relative_to(PROJECT).as_posix(),'conversion':converted,'files':{p.relative_to(stage).as_posix():sha(p) for p in stage.rglob('*') if p.is_file()}})
        json_write(stage/'receipt.json',meta); stage.rename(base)
    print('CONVERTIDO',aid,flush=True); return base,meta

def search(q,kind):
    for a in api(q=q,type=kind,limit=30,include='tagData,displayData,downloadData'):
        print(a.get('assetId'),a.get('displayName'),a.get('dataType'), 'https://ambientcg.com/a/'+str(a.get('assetId')))

def verify_profile():
    pointer=ROOT/'active.json'; data=json.loads(pointer.read_text(encoding='utf-8'))
    slots=set(data.get('layers',{})); partial=data.get('partial',False)
    if data.get('island')!='nomade' or data.get('schema')!=1 or not slots or not slots<=SLOTS or (not partial and slots!=SLOTS) or (partial and data.get('runtime_size')!=1024) or data.get('runtime_size') not in (1024,2048): raise ValueError('Manifesto inválido')
    checked=set()
    def local(rel, subtree):
        p=(PROJECT/rel).resolve()
        if not p.is_relative_to((ROOT/subtree).resolve()): raise ValueError('Caminho fora do cache local')
        return p
    for slot, item in data['layers'].items():
        receipt=local(item['receipt'],'library'); folder=receipt.parent
        if folder not in checked:
            if not cache_valid(folder): raise ValueError('Cache PBR inválido: '+str(folder))
            meta=json.loads(receipt.read_text(encoding='utf-8')); source=local(meta['source_receipt'],'source_cache').parent
            if source not in checked and not cache_valid(source): raise ValueError('Cache de origem inválido: '+str(source))
            checked.add(source);checked.add(folder)
        for key in ('ah','nra'):
            p=local(item[key],'library')
            if p!=folder/'godot'/(key+'.png') or sha(p)!=item[key+'_sha256']: raise ValueError('Mapa divergente: '+slot+' '+key)
    print('PASS perfil local:',len(data['layers']),'camadas; enabled=',data['enabled'])
    return data

def run(args):
    if args.search: search(args.search,args.type); return
    if (PROJECT/"resources/nomade/allowed_assets.json").is_file() and not (getattr(args,"verify",False) or getattr(args,"enable",False) or args.disable):
        raise ValueError("Fase 01.6.1: somente os tres ZIPs autorizados. Use IMPORTAR_NOMADE_ASSETS.bat.")
    if getattr(args,'verify',False): verify_profile(); return
    if getattr(args,'enable',False):
        if (ROOT/'.import.lock').exists(): raise ValueError('Importação em curso')
        data=verify_profile(); data['enabled']=True; json_write(ROOT/'active.json',data); return
    if args.disable:
        pointer=ROOT/'active.json'
        if (ROOT/'.import.lock').exists(): raise ValueError('Importação em curso; aguarde antes de desativar')
        if pointer.exists():
            data=json.loads(pointer.read_text(encoding='utf-8')); data['enabled']=False; json_write(pointer,data)
        print('ambientCG desativado; base 01.6 preservada.'); return
    config=json.loads(SELECTION.read_text(encoding='utf-8'))
    if config['island']!='nomade' or set(config['layers'])!=SLOTS or not all(ID.fullmatch(x) for x in config['layers'].values()): raise ValueError('Perfil inválido')
    candidate=getattr(args,'candidate',None); atlas=getattr(args,'atlas',None)
    chosen=args.model or candidate or atlas
    if sum(bool(x) for x in (args.model,candidate,atlas))>1 or (chosen and not ID.fullmatch(chosen)): raise ValueError('ID inválido ou opções incompatíveis')
    layers=config['layers']; selected=[chosen] if chosen else sorted(set(layers.values()))
    resolution=args.resolution or config['source_resolution']; size=args.runtime_size or config['runtime_size']
    if size not in (1024,2048) or resolution not in ('2K','4K') or size>int(resolution[0])*1024: raise ValueError('Runtime maior que a fonte')
    ROOT.mkdir(parents=True,exist_ok=True)
    # No concurrent writers. A crash may leave lock; remove only after verifying process is gone.
    lock=ROOT/'.import.lock'
    try: fd=os.open(lock,os.O_CREAT|os.O_EXCL|os.O_WRONLY)
    except FileExistsError: raise ValueError('Importação em curso ou lock remanescente: '+str(lock))
    with os.fdopen(fd,'w') as f: f.write(str(os.getpid()))
    try:
        rows=api(id=','.join(selected),type='3DModel' if args.model else 'Atlas' if atlas else 'Material',limit=len(selected),include='downloadData,displayData,tagData'); by_id={x['assetId']:x for x in rows}
        if set(selected)-by_id.keys(): raise ValueError('IDs não encontrados: '+str(set(selected)-by_id.keys()))
        results={}
        for aid in selected:
            if atlas:
                row=choose(by_id[aid],resolution); results[aid]=source_cache(by_id[aid],row,resolution)
            else:
                results[aid]=acquire(by_id[aid],resolution,size,bool(args.model),args.variant)
        if chosen:
            print('Recurso armazenado para revisão manual; perfil ativo inalterado.'); return
        mapping={}
        for slot,aid in layers.items():
            folder,receipt=results[aid]; rel=(folder/'godot').relative_to(PROJECT).as_posix()
            mapping[slot]={'asset_id':aid,'ah':rel+'/ah.png','nra':rel+'/nra.png','receipt':(folder/'receipt.json').relative_to(PROJECT).as_posix(),'ah_sha256':receipt['files']['godot/ah.png'],'nra_sha256':receipt['files']['godot/nra.png']}
        json_write(ROOT/'active.json',{'schema':1,'island':'nomade','enabled':True,'runtime_size':size,'layers':mapping,'source_resolution':resolution})
        print(f'Perfil ativado: {len(mapping)} camadas, {len(results)} assets únicos. Importe no Godot antes de executar.')
    finally: lock.unlink(missing_ok=True)

def main():
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('--search'); p.add_argument('--type',default='Material,3DModel,Atlas'); p.add_argument('--resolution',choices=['2K','4K']); p.add_argument('--runtime-size',type=int,choices=[1024,2048]); p.add_argument('--model'); p.add_argument('--candidate'); p.add_argument('--atlas'); p.add_argument('--variant'); p.add_argument('--disable',action='store_true'); p.add_argument('--verify',action='store_true'); p.add_argument('--enable',action='store_true'); args=p.parse_args()
    try: run(args)
    except (OSError,ValueError,KeyError,TypeError,ImportError,zipfile.BadZipFile) as e: print('ERRO:',e,file=sys.stderr); return 1
    return 0
if __name__=='__main__': sys.exit(main())
