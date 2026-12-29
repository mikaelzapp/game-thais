#!/usr/bin/env python3
"""Biblioteca fechada do Nômade. Powered by Poly Haven (https://polyhaven.com)."""
import argparse, hashlib, json, os, re, shutil, sys, time, struct, urllib.request, urllib.parse, urllib.error, zipfile
from pathlib import Path, PurePosixPath
from datetime import datetime, timezone
P=Path(__file__).resolve().parents[1]
MAN=P/'resources/nomade/allowed_assets.json'
SRC=P/'assets/nomade/source/polyhaven'
OUT=P/'assets/nomade/processed'
TERRAIN={'Ground078','Ground110','Grass004'}
MODELS={'pine_tree_01':'tree','fir_tree_01':'tree','pine_sapling_medium':'tree','grass_bermuda_01':'grass','grass_medium_01':'grass','grass_medium_02':'grass','moss_01':'plant','dandelion_01':'flower','flower_heliophila':'flower','flower_empodium':'flower','fern_02':'plant','shrub_01':'plant','pine_roots':'detail','tree_stump_01':'detail'}
ALLOWED=TERRAIN|MODELS.keys()
HOSTS={'api.polyhaven.com','dl.polyhaven.org','dl.polyhaven.com','cdn.polyhaven.com'}
UA='ProjetoThais-NomadeAssetImporter/1.6.1 (development; Powered by Poly Haven)'
MAX=1024**3

def digest(p,kind='sha256'):
    h=hashlib.new(kind)
    with p.open('rb') as f:
        for b in iter(lambda:f.read(1024*1024),b''): h.update(b)
    return h.hexdigest()
def write(p,obj):
    p.parent.mkdir(parents=True,exist_ok=True); tmp=p.with_suffix(p.suffix+'.tmp');tmp.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n',encoding='utf-8');os.replace(tmp,p)
def safe_rel(s):
    if not isinstance(s,str) or '\\' in s or ':' in s or '%' in s or '?' in s or '#' in s or any(ord(c)<32 for c in s): raise ValueError('Caminho inválido: '+str(s))
    q=PurePosixPath(s)
    if q.is_absolute() or not q.parts or any(x in ('.','..') or x.endswith((' ','.')) or re.fullmatch(r'(?i)(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\..*)?',x) for x in q.parts): raise ValueError('Caminho inseguro: '+s)
    return Path(*q.parts)
def local(base,s):
    p=base/safe_rel(s)
    if not p.resolve().is_relative_to(base.resolve()): raise ValueError('Caminho fora da biblioteca')
    return p
def url_ok(url):
    u=urllib.parse.urlparse(url)
    if u.scheme!='https' or u.hostname not in HOSTS or u.username or u.password or u.port not in (None,443): raise ValueError('URL não autorizada: '+url)
    return url
class Redirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,req,fp,code,msg,headers,newurl): return super().redirect_request(req,fp,code,msg,headers,url_ok(newurl))
OPENER=urllib.request.build_opener(Redirect())
def request(url): return OPENER.open(urllib.request.Request(url_ok(url),headers={'User-Agent':UA}),timeout=240)
def api(path):
    for attempt in range(3):
        try:
            with request('https://api.polyhaven.com/'+path) as r:
                blob=r.read(20*1024**2+1)
                if len(blob)>20*1024**2:raise ValueError('Resposta API acima do limite')
                return json.loads(blob)
        except urllib.error.HTTPError as exc:
            if exc.code not in (429,500,502,503,504) or attempt==2:raise
            delay=exc.headers.get('Retry-After','');time.sleep(min(120,int(delay)) if delay.isdecimal() else 2**(attempt+1))
def get_manifest():
    m=json.loads(MAN.read_text(encoding='utf-8')); entries=m['assets']; ids=[x['id'] for x in entries]
    if m.get('island')!='nomade' or len(ids)!=17 or set(ids)!=ALLOWED: raise ValueError('Manifesto deve conter exatamente os 17 IDs autorizados')
    for x in entries:
        if x['license']!='CC0-1.0' or x['origin']!=('ambientCG' if x['id'] in TERRAIN else 'Poly Haven'): raise ValueError('Origem/licença inválida')
    return m

def select(data,res):
    if res not in ('1k','2k'):
        raise ValueError('Resolução fora da biblioteca')
    for fmt in ('blend','gltf','glb'):
        for r in (res,'1k') if res!='1k' else ('1k',):
            section=data.get(fmt,{}).get(r,{})
            if not isinstance(section,dict): continue
            for k in (fmt,'glb','gltf') if fmt in ('gltf','glb') else ('blend',):
                row=section.get(k)
                if isinstance(row,dict) and 'url' in row: return r,row
    raise ValueError('Sem pacote GLTF/GLB/BLEND autorizado na resolução pedida')
def plan(row):
    name=urllib.parse.unquote(urllib.parse.urlparse(row['url']).path.rsplit('/',1)[-1]); files={name:row}
    def add_deps(r,prefix=PurePosixPath('.')):
        for rel,dep in r.get('include',{}).items():
            key=(prefix/PurePosixPath(safe_rel(rel).as_posix())).as_posix()
            if key.casefold() in {x.casefold() for x in files}: raise ValueError('Dependência duplicada: '+key)
            files[key]=dep;add_deps(dep,PurePosixPath(key).parent)
    add_deps(row)
    for rel,v in files.items():
        safe_rel(rel);url_ok(v['url']); size=int(v['size']); md5=v.get('md5','')
        if size<=0 or size>MAX or not re.fullmatch('[a-fA-F0-9]{32}',md5): raise ValueError('Metadados de integridade ausentes: '+rel)
    if sum(int(v['size']) for v in files.values())>2*MAX: raise ValueError('Pacote acima do limite')
    return name,files

def fetch(row,dst):
    expected=int(row['size']); md5=row['md5'].lower();dst.parent.mkdir(parents=True,exist_ok=True)
    if dst.is_file() and dst.stat().st_size==expected and digest(dst,'md5')==md5: return
    part=dst.with_suffix(dst.suffix+'.part')
    for attempt in range(3):
        try:
            with request(row['url']) as r,part.open('wb') as f:
                n=0
                while b:=r.read(1024*1024):
                    n+=len(b)
                    if n>expected: raise ValueError('Tamanho excedido')
                    f.write(b)
            if part.stat().st_size!=expected or digest(part,'md5')!=md5: raise ValueError('Hash/tamanho não confere')
            os.replace(part,dst);return
        except (OSError,ValueError) as e:
            part.unlink(missing_ok=True)
            if attempt==2: raise
            time.sleep(2**attempt)

def validate_gltf(path):
    if path.suffix.lower()=='.gltf':
        data=json.loads(path.read_text(encoding='utf-8'))
    elif path.suffix.lower()=='.glb':
        with path.open('rb') as f:
            magic,version,total=struct.unpack('<4sII',f.read(12));size,kind=struct.unpack('<I4s',f.read(8))
            if magic!=b'glTF' or version!=2 or total!=path.stat().st_size or kind!=b'JSON' or size>32*1024**2:raise ValueError('GLB inválido')
            data=json.loads(f.read(size))
    else:return
    for x in data.get('buffers',[])+data.get('images',[]):
        uri=x.get('uri')
        if uri and not uri.startswith('data:'):
            if not local(path.parent,uri).is_file(): raise ValueError('Dependência ausente: '+uri)

def receipt_valid(folder,receipt):
    try:return bool(receipt['files']) and all(local(folder,k).is_file() and digest(local(folder,k))==v for k,v in receipt['files'].items())
    except (KeyError,OSError,ValueError):return False

def acquire(entry):
    aid=entry['id']; folder=SRC/aid; rp=folder/'receipt.json'
    if rp.exists():
        rec=json.loads(rp.read_text(encoding='utf-8'))
        if rec.get('id')==aid and receipt_valid(folder,rec):return rec
        raise ValueError('Cache inválido; preserve e mova a pasta antes de repetir: '+str(folder))
    meta=api('info/'+aid); data=api('files/'+aid); resolution,row=select(data,entry['preferred_resolution']);name,files=plan(row)
    folder.mkdir(parents=True,exist_ok=True)
    from concurrent.futures import ThreadPoolExecutor
    paths=[(v,local(folder,rel)) for rel,v in files.items()]
    with ThreadPoolExecutor(max_workers=3) as pool:
        jobs=[pool.submit(fetch,v,path) for v,path in paths]
        for job in jobs:job.result()
    validate_gltf(local(folder,name))
    rec={'id':aid,'main':name,'resolution':resolution,'license':'CC0-1.0','url':entry['url'],'authors':meta.get('authors',{}),'downloaded_at':datetime.now(timezone.utc).isoformat(),'files':{k:digest(local(folder,k)) for k in files},'supplier_md5':{k:v['md5'] for k,v in files.items()},'supplier_urls':{k:v['url'] for k,v in files.items()}}
    write(rp,rec);return rec



def infer_main(asset_id, names):
    stems=[n for n in names if n.lower().endswith(('.blend','.glb','.gltf'))]
    if stems:
        for cand in stems:
            if Path(cand).stem.startswith(asset_id):
                return cand
        return stems[0]
    return None

def safe_zip_members(zf):
    out=[]
    for name in zf.namelist():
        safe_rel(name)
        info=zf.getinfo(name)
        if info.file_size<0 or info.file_size>MAX: raise ValueError('Membro ZIP acima do limite: '+name)
        out.append(name)
    return out

def ingest_local_zip(entry, zip_path):
    aid=entry['id']; zip_path=Path(zip_path)
    if not zip_path.is_file(): raise FileNotFoundError(zip_path)
    folder=SRC/aid; folder.mkdir(parents=True,exist_ok=True)
    rp=folder/'receipt.json'
    source_name='source'+zip_path.suffixes[-2]+zip_path.suffixes[-1] if ''.join(zip_path.suffixes[-2:]).lower()=='.blend.zip' else 'source'+zip_path.suffix
    dst_zip=folder/source_name
    if not dst_zip.exists() or digest(dst_zip)!=digest(zip_path): shutil.copy2(zip_path,dst_zip)
    with zipfile.ZipFile(dst_zip) as zf:
        members=safe_zip_members(zf)
        for m in members:
            target=local(folder,m)
            target.parent.mkdir(parents=True,exist_ok=True)
            if m.endswith('/'):
                target.mkdir(parents=True,exist_ok=True)
                continue
            data=zf.read(m)
            target.write_bytes(data)
    files={}
    for path in sorted(folder.rglob('*')):
        if path.is_file() and path.name!='receipt.json':
            files[path.relative_to(folder).as_posix()]=digest(path)
    main=infer_main(aid,files.keys())
    rec={
        'id':aid,
        'main':main,
        'resolution':'1k',
        'license':'CC0-1.0',
        'url':entry['url'],
        'downloaded_at':datetime.now(timezone.utc).isoformat(),
        'files':files,
        'source_sha256':digest(dst_zip),
        'source_zip':dst_zip.relative_to(P).as_posix(),
        'ingest':'local-zip'
    }
    write(rp,rec)
    entry.update(status='downloaded',resolution='1k',original_files=[(folder/k).relative_to(P).as_posix() for k in files],sha256=rec['source_sha256'],authors={},materials=None,triangles=None,lods=[],error=None)
    return rec
def terrain_manifest(m):
    import import_ambientcg as acg
    p=acg.verify_profile(); layers=p['layers']; ids={v['asset_id'] for v in layers.values()}
    if ids!=TERRAIN:raise ValueError('Perfil PBR contém IDs não autorizados ou ausentes')
    # map the supplied materials to the artistic roles in the current specification.
    by={v['asset_id']:v for v in layers.values()}
    p['layers']={s:by[a] for s,a in {'dry':'Ground078','forest':'Ground078','grass':'Grass004','pebbles':'Ground110','wet':'Ground110'}.items()}
    write(acg.ROOT/'active.json',p)
    for e in m['assets']:
        if e['id'] not in TERRAIN:continue
        r=by[e['id']]; receipt=json.loads((P/r['receipt']).read_text(encoding='utf-8')); src=P/receipt['source_receipt']; z=src.parent/'source.zip'
        e.update(status='imported',resolution=receipt['conversion'].get('source_dimensions',{}).get('albedo',[1024,1024]),original_files=[z.relative_to(P).as_posix()],processed_files={str((P/r['receipt']).parent.relative_to(P)/k).replace('\\','/'):v for k,v in receipt['files'].items()},sha256=digest(z),triangles=None,materials=1,lods=[])

def verify(m):
    for e in m['assets']:
        for p,h in e.get('processed_files',{}).items():
            if digest(local(P,p))!=h:raise ValueError('Hash divergente: '+p)
        if e['id'] in TERRAIN:
            if digest(local(P,e['original_files'][0]))!=e['sha256']: raise ValueError('ZIP divergente')
        elif e['status'] in ('downloaded','processed'):
            f=SRC/e['id'];r=json.loads((f/'receipt.json').read_text(encoding='utf-8'))
            if not receipt_valid(f,r):raise ValueError('Fonte alterada: '+e['id'])
    for base in (SRC,OUT/'models',P/'assets/nomade/ambientcg/library',P/'assets/nomade/ambientcg/source_cache'):
        if base.exists():
            unknown={x.name for x in base.iterdir() if x.is_dir()}-(TERRAIN if 'ambientcg' in base.parts else MODELS.keys())
            if unknown:raise ValueError('IDs não autorizados: '+str(unknown))
    import import_ambientcg as acg
    profile=acg.verify_profile()
    if {v['asset_id'] for v in profile['layers'].values()}!=TERRAIN:raise ValueError('Seleção PBR fora da biblioteca')
    print('PASS manifesto e hashes; modelos processados:',sum(e['status']=='processed' for e in m['assets']))

def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--verify',action='store_true');parser.add_argument('--terrain-only',action='store_true');parser.add_argument('--asset',choices=sorted(MODELS));parser.add_argument('--local-zip',action='append',default=[],help='Registrar asset local no formato id=/caminho/arquivo.zip');args=parser.parse_args()
    m=get_manifest()
    if args.verify:verify(m);return 0
    SRC.mkdir(parents=True,exist_ok=True);(SRC.parent/'.gdignore').touch()
    lock=SRC.parent/'.nomade_import.lock';fd=os.open(lock,os.O_CREAT|os.O_EXCL|os.O_WRONLY);os.close(fd)
    failed=0
    try:
        terrain_manifest(m);write(MAN,m)
        if args.terrain_only:return 0
        print('Powered by Poly Haven — https://polyhaven.com')
        local_specs={}
        for spec in args.local_zip:
            if '=' not in spec: raise ValueError('--local-zip deve usar id=caminho.zip')
            aid,raw=spec.split('=',1)
            if aid not in MODELS: raise ValueError('Asset local não autorizado: '+aid)
            local_specs[aid]=raw
        for e in m['assets']:
            if e['id'] not in MODELS or (args.asset and e['id']!=args.asset):continue
            try:
                if e['id'] in local_specs:
                    ingest_local_zip(e, local_specs[e['id']])
                else:
                    r=acquire(e);e.update(status='downloaded' if e['status']!='processed' else 'processed',resolution=r['resolution'],original_files=[(SRC/e['id']/k).relative_to(P).as_posix() for k in r['files']],sha256=r['files'],authors=r.get('authors',{}))
                e.pop('error',None);print('PASS',e['id'],flush=True)
            except Exception as exc:
                failed+=1;e['error']=str(exc);print('ERRO',e['id'],exc,flush=True)
            write(MAN,m)
            time.sleep(.2)
        verify(m);return int(bool(failed))
    finally:lock.unlink(missing_ok=True)
if __name__=='__main__':sys.exit(main())
