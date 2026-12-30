"""Execute: blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/process_nomade_assets.py -- [--asset ID].
Keep sources intact. Export one mesh per LOD, sharing packed maps and sampling the source canopy for foliage cards.
"""
import sys, argparse, json, shutil, tempfile, math, os
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import import_nomade_assets as a

from nomade_blend import prepare

def run():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--asset',choices=sorted(a.MODELS));args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    m=a.get_manifest();failed=0;out=a.OUT/'models';out.mkdir(parents=True,exist_ok=True)
    for e in m['assets']:
        aid=e['id'];
        if aid not in a.MODELS or args.asset and aid!=args.asset:continue
        folder=a.SRC/aid; dest=out/aid
        try:
            r=json.loads((folder/'receipt.json').read_text(encoding='utf-8'))
            if r['id']!=aid or not a.receipt_valid(folder,r):raise ValueError('Fonte ausente ou inválida')
            if dest.exists():
                report=json.loads((dest/'receipt.json').read_text(encoding='utf-8'))
                if report['source_sha256']!=r['files'] or not a.receipt_valid(dest,report):raise ValueError('Resultado anterior inválido; mova a pasta após backup')
            else:
                with tempfile.TemporaryDirectory(dir=out) as td:
                    stage=Path(td)/aid;stage.mkdir();lods=prepare(a.local(folder,r['main']),e,stage)
                    report={'id':aid,'source_sha256':r['files'],'lods':lods,'files':{x.name:a.digest(x) for x in stage.iterdir()}};a.write(stage/'receipt.json',report);stage.rename(dest)
            e.update(status='processed',lods=report['lods'],triangles=report['lods'][0]['triangles'],materials=report['lods'][0]['materials'],processed_files={(dest/k).relative_to(a.P).as_posix():v for k,v in report['files'].items()});e.pop('error',None);e.pop('processing_error',None);print('PASS',aid,flush=True)
        except Exception as exc:import traceback;traceback.print_exc();failed+=1;e['processing_error']=str(exc);print('ERRO',aid,exc,flush=True)
        a.write(a.MAN,m)
    a.verify(m)
    if failed:raise RuntimeError(f'{failed} assets não processados')
def main():
    a.SRC.parent.mkdir(parents=True,exist_ok=True)
    lock=a.SRC.parent/'.nomade_import.lock';fd=os.open(lock,os.O_CREAT|os.O_EXCL|os.O_WRONLY);os.close(fd)
    try:run()
    finally:lock.unlink(missing_ok=True)
if __name__=='__main__':main()
