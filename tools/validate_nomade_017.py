"""Run local validation on an imported copy. Never download or regenerate geography."""
from pathlib import Path
import argparse
import subprocess
import sys
import os
import re

ROOT=Path(__file__).resolve().parents[1]
LOG=ROOT/'docs/01_7'
from validate_nomade_suite import HEADLESS


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('godot',type=Path)
    parser.add_argument('--only',choices=['offline','import','legacy','runtime','gallery','photos','evidence','route'])
    opts=parser.parse_args()
    exe=str(opts.godot.resolve(strict=True))
    LOG.mkdir(exist_ok=True,parents=True)
    def run(name,args,marker,allow_warning=False):
        path=LOG/(name+'.log')
        with path.open('wb') as f:
            rc=subprocess.run(args,cwd=ROOT,stdout=f,stderr=subprocess.STDOUT,timeout=850,
                              env=dict(os.environ,PYTHONUTF8='1',PYTHONDONTWRITEBYTECODE='1')).returncode
        s=path.read_text(encoding='utf8',errors='replace')
        if rc or marker not in s or re.search('ERROR:|Parse Error:|Traceback |Shader compilation failed',s) or ('WARNING:' in s and not allow_warning):
            raise SystemExit('Failed '+name+' (see '+str(path)+')')
        print('PASS',name,flush=True)
    def selected(task):
        return opts.only in [task,None]
    py=[sys.executable,'-B','-u']
    gd=[exe,'--path',str(ROOT)]
    graphics=gd+['--rendering-method','forward_plus','--borderless','--resolution','1920x1080','--position','0,0','--script']
    if selected('offline'):
        run('integrity01',py+['tests/check_nomade_017.py'],'PASS integrity 01.7')
        run('legacy_assets',py+['tools/import_nomade_assets.py','--verify'],'modelos processados: 14')
    if selected('import'):
        run('import_current',gd+['--headless','--editor','--import'],'Godot Engine')
    if selected('legacy'):
        run('unit',py+['-m','unittest','discover','-s','tests','-p','test_*.py','-v'],'OK')
        for script,marker in HEADLESS.items():
            run('legacy_'+script,gd+['--headless','--script','res://tests/validate_'+script+'.gd','--quit-after','20000'],marker,script=='carpet')
    if selected('runtime'):
        run('runtime_017',graphics+['res://tests/validate_nomade_017.gd','--quit-after','6000'],'REBORN failures=0')
        run('runtime_0161',graphics+['res://tests/validate_nomade.gd','--quit-after','20000','--','--official-required','--ambientcg-required'],'Falhas nomade: 0')
    if selected('route'):
        run('route',graphics+['res://tests/nomade_route_017.gd','--quit-after','24000'],'ROUTE failed=false')
    if selected('gallery'):
        run('gallery_final',gd+['--rendering-method','forward_plus','--resolution','640x360','--script','res://tests/gallery_017.gd','--quit-after','3000'],'GALLERY PASS 119')
    if selected('photos'):
        for series in ['before','reborn']:
            run(series,graphics+['res://tests/nomade_017.gd','--',series,'--measure'],'FINISH '+series+' failed=false')
    if selected('evidence'):
        run('capture_check',py+['tests/check_nomade_017_capture.py'],'PASS 116 model')


if __name__=='__main__':
    main()
