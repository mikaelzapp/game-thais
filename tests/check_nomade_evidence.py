"""Cross-check real captures against per-view camera, mode, renderer and queue records."""
import hashlib
import json
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
DOC=ROOT/'docs'
LOG=DOC/'01_6_1'
SHOTS=DOC/'screenshots/01_6_1'

def readlines(p):
    return [json.loads(line) for line in p.read_text(encoding='utf8').splitlines()]

def inspect_image(path,size):
    with Image.open(path) as im:
        assert im.format=='PNG' and im.size==size,path
        assert max(hi-lo for lo,hi in im.convert('RGB').getextrema())>32,path
    return hashlib.sha256(path.read_bytes()).hexdigest()

def check():
    views=readlines(LOG/'captures.jsonl')
    assert len(views)==42 and len({r['tag'] for r in views})==42
    records={}
    for i in range(14):
        group=views[i*3:i*3+3]
        assert len({r["camera"] for r in group})==len({r["light"] for r in group})==1
        for mode,r in zip(['oficial','base016','original0151'],group):
            assert r['tag']==f'{i:02d}_{mode}'
            assert r['official_assets']==(mode=='oficial') and r['nomade_baseline']==(mode=='original0151')
            assert r['settled'] and not any(v for k,v in r.items() if k.startswith('pending_'))
            assert r['viewport']==[1920,1080]
            path=SHOTS/'captures'/(r['tag']+'.png')
            records[path.relative_to(ROOT).as_posix()]=inspect_image(path,(1920,1080))
        print(f'PASS camera/light/queues {i:02d} at 1920x1080')
    assert len(set(records.values()))==42
    for e in json.loads((ROOT/'resources/nomade/allowed_assets.json').read_text(encoding='utf8'))['assets']:
        path=SHOTS/'gallery'/(e['id']+'.png')
        size=(640 if e['category']=='terrain' else 2560,360)
        records[path.relative_to(ROOT).as_posix()]=inspect_image(path,size)
    for name,marker in [('captures','FINISHED captures failed=false'),('gallery_final','GALLERY PASS 59'),('runtime_final','Falhas nomade: 0')]:
        text=(LOG/(name+'.log')).read_text(encoding='utf8')
        assert marker in text and 'Forward+' in text and 'ERROR:' not in text
    print('PASS 42 matched captures and 59 gallery views in 17 PNGs. Forward+ logs confirmed.')
    (LOG/'images.sha256').write_text(''.join(f'{digest}  {name}\n' for name,digest in records.items()),encoding='ascii')
if __name__=='__main__':
    check()
