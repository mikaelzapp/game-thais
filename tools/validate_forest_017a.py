"""Single sequential run. Never publish, enable editor plugins or rebake the geography."""
from pathlib import Path
import argparse, hashlib, json, os, re, sys, subprocess
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
D=ROOT/'docs/01_7a'
SHOTS=ROOT/'docs/screenshots/01_7a'
CFG=ROOT/'resources/nomade/forest'
if not __debug__:raise SystemExit("Run without -O")

def lines(name):
    return [json.loads(s) for s in (D/(name+'.jsonl')).read_text(encoding='utf8').splitlines() if s]

def execute(cmd,name,marker):
    log=D/(name+'.log')
    with log.open('wb') as f:
        run=subprocess.run(cmd,cwd=ROOT,env=dict(os.environ,PYTHONUTF8='1',PYTHONDONTWRITEBYTECODE='1'),stdout=f,stderr=subprocess.STDOUT)
    if run.returncode:
        raise SystemExit(f"{name} failed ({run.returncode}). See {log}")
    inspect_log(name,marker)
    print(name,'OK',flush=True)

def inspect_log(name,marker):
    text=(D/(name+'.log')).read_text(encoding='utf8',errors='replace')
    text=re.sub(r'\x1b\[[0-9;]*m','',text)
    if not text.strip() or marker not in text or re.search('ERROR:|Parse Error|compilation failed|Traceback|leaked at exit',text,re.I):
        raise SystemExit(f"Missing completion or error in {name}.log\n{text[-650:]}")
    if name not in ['cleanimport','offline2']:
        assert 'Forward+' in text and 'v4.8' in text,name
    return text

def benchmark(a,b,travel):
    out=['# Floresta ancestral · medições 01.7A','',
         'Godot 4.8 Forward+ em Vulkan, 1920 × 1080, VSync desativado, perfil médio 1. A referência é a cena do mesmo projeto com a camada florestal desativada. A biblioteca permanece aberta nos dois casos. A memória indica a alocação estática do motor e o contador de vídeo do renderizador, em MiB. Não equivale ao consumo total do processo.','',
         '## Percurso com streaming','',
         '| Versão | Quadros | FPS | p95 ms | p99 ms | Pico ms | Acima de 33,33 ms | Fila máxima da floresta | Maior trabalho da floresta ms |',
         '|---|---:|---:|---:|---:|---:|---:|---:|---:|']
    for t in travel:
        label='01.7A' if t['expansion'] else '01.7'
        out.append(f"| {label} | {t['frames']} | {t['fps']:.2f} | {t['p95_ms']:.2f} | {t['p99_ms']:.2f} | {t['max_ms']:.2f} | {t['above_33ms']} | {t['forest_max_queue']} | {t['end']['forest'].get('max_job_us',0)/1000:.2f} |")
    out+=['','Sete trechos de 2,1 s com a mesma trajetória. A fila mede lotes, regiões de raízes e células físicas em espera. A coluna de trabalho cronometra a execução de _process da floresta, incluindo a criação incremental de formas. O pico de quadro mede o intervalo inteiro entre duas imagens.','',
          '## Câmeras fixas','',
          '| Vista | Versão | FPS | p95 ms | p99 ms | Pico ms | RAM | VRAM | Desenhos | Primitivas | Triângulos da extensão |',
          '|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|']
    for first,last in zip(a,b):
        if 'fps' not in last:continue
        for q in (first,last):
            out.append(f"| {q['name']} | {q['revision']} | {q['fps']:.2f} | {q['p95']:.2f} | {q['p99']:.2f} | {q['peak']:.2f} | {q['static_ram_bytes']/2**20:.1f} | {q['vram_bytes']/2**20:.1f} | {int(q['draw_calls'])} | {int(q['rendered_primitives'])} | {q['forest'].get('triangles',0)} |")
    out+=['','Cada tomada cronometrada dura ao menos cinco segundos após a estabilização. Desenhos, primitivas e memória são amostras da vista, fora da gravação do PNG. Os triângulos contabilizam as instâncias ativas e raízes antes do descarte por câmera. O contador de primitivas do renderizador pode incluir múltiplos passes. O perfil não garante 60 FPS em cada quadro.','',
         '[Antes](01_7a/before.jsonl) · [Depois](01_7a/forest.jsonl) · [Rota](01_7a/route.jsonl) · [Testes](01_7a/validation.txt) · [Imagens](NOMADE_COMPARAR_01_7A.html)','']
    (D.parent/'NOMADE_BENCHMARK_01_7A.md').write_text('\n'.join(out),encoding='utf8')

def evidence():
    logs={'cleanimport':'loading_editor_layout','offline2':'PASS offline 01.7A','isolation':'REBORN failures=0','physics3':'FOREST failures=0','gallery2':'LODs=4 surfaces=458 failures=0','before':'FINISH before failed=false','forest':'FINISH forest failed=false','flight':'ROUTE failed=false'}
    txt=[]
    for k,v in logs.items():txt.extend([k+'.log',inspect_log(k,v),''])
    before,after,flight=[lines(k) for k in ['before','forest','route']]
    approved=json.loads((CFG/'forest_017a.json').read_bytes())['approved']
    assert len(before)==len(after)==15 and len(flight)==2
    assert [t['expansion'] for t in flight]==[False,True]
    assert all(t['seconds']>=14.7 and t['quality']==1 and t['resolution']=='(1920, 1080)' for t in flight)
    assert flight[1]['end']['forest']['active'] and flight[1]['end']['forest']['pool_reuse']>0
    images={}
    def check_image(file):
        with Image.open(file) as im:
            assert im.size==(1920,1080) and im.format=='PNG',file
            im.verify()
        images[file.relative_to(SHOTS).as_posix()]=hashlib.sha256(file.read_bytes()).hexdigest()
        return images[file.relative_to(SHOTS).as_posix()]
    for i,(x,y) in enumerate(zip(before,after)):
        assert x['view']==y['view']==i and x['camera']==y['camera'] and x['light']==y['light'] and x['stable'] and y['stable']
        assert x['quality']==y['quality']==1 and not x['forest'] and y['forest']['active'] and y['forest']['pending']==0
        assert x['reborn']['active'] and y['reborn']['active']
        assert check_image(SHOTS/'before'/f'{i:02d}.png')!=check_image(SHOTS/'forest'/f'{i:02d}.png')
        if i in [0,1,10,12,13]:
            for t in (x,y):
                assert t['duration']>=5 and t['frames']>0 and 0<t['p95']<=t['p99']<=t['peak']
    for name in [k+'_0' for k in approved]+[f'ancient_{i}' for i in (1,2,3)]+[k+'_volumes' for k in ('ancient','cave','grove_3','birch_2')]:
        check_image(SHOTS/'gallery'/(name+'.png'))
    (D/'screenshots.json').write_text(json.dumps(images,indent=2)+'\n',encoding='utf8')
    benchmark(before,after,flight)
    txt.append(f"Paired cameras {len(after)}, verified Full HD PNGs {len(images)}")
    minimum=min([q['fps'] for q in after if 'fps' in q]+[flight[1]['fps']])
    txt.append(f"Min measured mean FPS (01.7A) {minimum:.2f} at 1080p medium")
    (D/'validation.txt').write_text('\n'.join(txt)+'\n',encoding='utf8')
    print('\n'.join(txt[-2:]))
    if minimum<60:raise SystemExit('Below target')

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--godot')
    p.add_argument('--verify-only',action='store_true',help='Check stored evidence without starting the engine')
    p.add_argument('--require-raw',action='store_true')
    args=p.parse_args()
    if not args.verify_only:
        if not args.godot:p.error('--godot is required for a live test')
        game=[args.godot,'--path',str(ROOT)]
        execute(game+['--headless','--recovery-mode','--import'],'cleanimport','loading_editor_layout')
        execute([sys.executable,'-B','tools/check_forest_017a.py']+(['--require-raw'] if args.require_raw else []),'offline2','PASS offline')
        base=game+['--rendering-method','forward_plus','--borderless','--resolution','1920x1080','--position','0,0','--script']
        for script,log,marker,flags in [
            ('validate_nomade_017','isolation','REBORN failures=0',[]),
            ('validate_forest_017a','physics3','FOREST failures=0',[]),
            ('gallery_forest_017a','gallery2','GALLERY exhibits=65',[]),
            ('forest_capture','before','FINISH before failed=false',['before','--measure']),
            ('forest_capture','forest','FINISH forest failed=false',['forest','--measure']),
            ('nomade_route_017','flight','ROUTE failed=false',['--forest'])]:
            execute(base+['res://tests/'+script+'.gd','--quit-after','45000','--']+flags,log,marker)
    evidence()
if __name__=='__main__':main()
