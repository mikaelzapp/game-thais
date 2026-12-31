"""Validate 01.8 on the real scene. The reference series is immutable."""
from pathlib import Path
import argparse, hashlib, json, re, subprocess, sys
from PIL import Image
import numpy as np

ROOT=Path(__file__).resolve().parents[1]
D=ROOT/'docs/01_8'
SHOTS=ROOT/'docs/screenshots/01_8'
NAMES=['Baixo','Médio','Alto','Ultra','Cinemático']
EXPECTED={
    'before':'FINISH before failed=false',
    'editor_before':'objects=3114 save=0',
    'cleanimport':'loading_editor_layout',
    'offline':'OFFLINE OK',
    'ecology':'move/remove/hide/restore=true',
    'plugin':'THAIS WORLD EDITOR FAILURES: 0',
    'reborn':'REBORN failures=0',
    'forest':'FOREST failures=0',
    'runtime':'15 controls + 5 profiles + F12 failures=0',
    'editor_after':'EDITOR END failed=false',
    'after':'FINISH after failed=false',
    'lighting':'FINISH lighting failed=false',
    'extras':'FINISH extras failed=false',
    'profiles':'FINISH profiles failed=false',
    'sdfgi':'FINISH sdfgi failed=false',
    'session_1':'failed=false',
    'session_2':'failed=false'
}
if not __debug__:raise SystemExit('Do not disable assertions')

def rows(name):
    return [json.loads(l) for l in (D/(name+'.jsonl')).read_text(encoding='utf8').splitlines() if l]

def log_text(name):
    p=D/(name+'.log')
    if p.is_file():
        text=p.read_text(encoding='utf8',errors='replace')
    else:
        text=(D/'validation.txt').read_text(encoding='utf8').split('===== '+name+' =====\n',1)[1].split('\n===== ',1)[0]
    text=re.sub(r'\x1b\[[0-9;]*m','',text).strip()
    finished=EXPECTED[name] in text
    if name=='profiles' and not finished and (D/'profiles_retry.txt').is_file():
        # The archived series stopped on the last postcondition. Retain the
        # first 14 samples only when the standalone retry really completed.
        finished=('FINISH cine_lake failed=false' in text and text.count('CAP ')==15
                  and rows(name)[-1:]==rows('cine_lake') and 'profiles_retry.txt' in text)
    assert finished and not re.search('ERROR:|Parse Error|compilation failed|Traceback|leaked at exit|failed=true',text,re.I),(name,text[-900:])
    if name not in ['cleanimport','offline','ecology','plugin']:
        assert 'Forward+' in text and 'Vulkan' in text and 'v4.8' in text,name
    return text

def execute(name,cmd):
    print('Running',name,flush=True)
    with (D/(name+'.log')).open('wb') as output:
        subprocess.run(cmd,stdout=output,stderr=subprocess.STDOUT,cwd=ROOT,check=True)
    log_text(name)

def png(series,view,hashes):
    p=SHOTS/series/('%02d.png'%view)
    with Image.open(p) as im:
        assert im.size==(1920,1080),p
        a=np.asarray(im.convert('RGB'))[::3,::3]
        assert a.std()>4,p
        magenta=(a[:,:,0]>242)&(a[:,:,1]<14)&(a[:,:,2]>242)
        assert magenta.mean()<.001,p
    hashes[p.relative_to(ROOT).as_posix()]=hashlib.sha256(p.read_bytes()).hexdigest()

def compare(a,b,repeat=False):
    if repeat:
        # A different sequence of look_at operations can round the translated
        # camera height by one float32 ULP. Require the same basis and X/Z.
        split=lambda r:[float(n) for n in re.findall(r'-?[0-9.]+',r['camera'])]
        p,q=split(a),split(b)
        assert len(p)==len(q)==12 and p[:10]==q[:10] and p[11]==q[11] and abs(p[10]-q[10])<=.00002,(p,q)
    else:
        assert a['camera']==b['camera'],(a['camera'],b['camera'])
    for k in ['view','name','light','sun','viewport']:
        assert a[k]==b[k],(k,a[k],b[k])
    assert a['stable'] and b['stable'] and b['enabled'] and b['fx_nodes']==9 and b['particles']<=440
    assert b['official_assets'] and b['forest']['active'] and b['reborn']['active']
    if 'fps' in a:
        assert b['duration']>=3 and b['frames']>0 and 0<b['p95']<=b['p99']<=b['peak']

def report(before,after,profiles,gi,long,logs):
    out=['# Nômade · medições 01.8','',
        'Godot 4.8, Vulkan Forward+, RTX 4050 Laptop, 1920 × 1080. VSync desativado nas vistas fixas. Cada amostra cronometra pelo menos três segundos após estabilização das filas e aquecimento. As faixas abaixo são médias por vista e não prometem um mínimo durante exploração.','',
        '## Cinco perfis','',
        '| Perfil | Solo FPS | Mata FPS | Lago FPS | Média ponderada por tempo | Pior p95 ms | Pico de VRAM amostrado MiB |',
        '|---|---:|---:|---:|---:|---:|---:|']
    for i,name in enumerate(NAMES):
        r=[x for x in profiles if x['graphics']==i]
        assert [x['view'] for x in r]==[0,5,8]
        fps=sum(x['frames'] for x in r)/sum(x['duration'] for x in r)
        out.append(f"| {name} | "+' | '.join(f"{x['fps']:.2f}" for x in r)+f" | {fps:.2f} | {max(x['p95'] for x in r):.2f} | {max(x['vram_bytes'] for x in r)/2**20:.1f} |")
    out+=['','## Câmeras e custo','',
          'A referência 01.7A usou qualidade 1. A série visual 01.8 usa Alto. As linhas Médio da série de perfis permitem conferir o custo na qualidade 1 onde há câmera em comum. A direção solar e a câmera coincidem. Os efeitos atmosféricos e a exposição fazem parte da alteração visual.','',
          '| Local | Série | FPS | p95 ms | p99 ms | Máx. ms | RAM MiB | VRAM MiB | Draw calls | Primitivas | Triângulos locais |',
          '|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|']
    for name,data in [('01.7A',before),('01.8 Alto',after),('Perfis',profiles),('Ultra + SDFGI',gi)]:
        for x in data:
            if 'fps' not in x:continue
            label=NAMES[x['graphics']] if name=='Perfis' else name
            t=sum([x['reborn']['object_triangles'],x['reborn']['blade_triangles'],x['forest']['triangles'],x.get('floor_triangles',0)])
            out.append(f"| {x['name']} | {label} | {x['fps']:.2f} | {x['p95']:.2f} | {x['p99']:.2f} | {x['peak']:.2f} | {x['static_ram_bytes']/2**20:.1f} | {x['vram_bytes']/2**20:.1f} | {int(x['draw_calls'])} | {int(x['rendered_primitives'])} | {t} |")
    out+=['','RAM estática e VRAM provêm dos monitores do motor. Os números não representam o consumo total do processo nem da placa. Chamadas, primitivas e memória são leituras de um quadro. Triângulos locais somam os lotes de Reborn, grama, FOREST e detalhes do solo ativos antes do descarte pela câmera. A medição de SDFGI é exploratória, com uma só câmera.','',
          '## Exploração','',
          'Perfil Médio, limite de 60 FPS, leitura a cada 30 s. O roteiro alterna voo, interação com a água, deslocamento à fogueira e caminhada física. O teste de estabilidade da implementação durante a fase incluiu concorrência com testes do editor e da física. O processo já estava aberto antes do ajuste final de densidade e iluminação. Os tempos de quadro deste percurso não servem para comparar perfis.','',
          logs['session_1'].split('EXPLORATION ')[-1],'']
    for key,label in [('static_ram_bytes','RAM estática'),('vram_bytes','VRAM')]:
        x=[r[key]/2**20 for r in long if r['seconds']>=60]
        out.append(f"{label} após o primeiro minuto, em MiB · mínimo {min(x):.2f}, máximo {max(x):.2f}, final {x[-1]:.2f}.\n")
    out+=['### Alto · sessão com espelho planar','',
          'Execução com limite de 45 FPS para o teste de estabilidade. A câmera visita o lago e o espelho em todos os ciclos. A tentativa inicial a 60 FPS foi interrompida por perda do dispositivo Vulkan. O registro [da falha](01_8/session_2_device_lost.txt) e os [eventos NVIDIA](01_8/device_events.txt) ficam separados da repetição. Não foi determinada a causa raiz. A limitação de FPS aplica-se somente ao teste prolongado.','',
          logs['session_2'].split('EXPLORATION ')[-1],'']
    high=rows('session_2')
    out.append(f"Atualizações do espelho durante o percurso · {high[-1]['reflection']}.\n")
    for key,label in [('static_ram_bytes','RAM estática'),('vram_bytes','VRAM')]:
        x=[r[key]/2**20 for r in high if r['seconds']>=60]
        out.append(f"{label} após o primeiro minuto, em MiB · mínimo {min(x):.2f}, máximo {max(x):.2f}, final {x[-1]:.2f}.\n")
    out+=['[Série temporal do Alto](01_8/session_2.jsonl) · [Registro de execução](01_8/validation.txt) · [Série temporal](01_8/session_1.jsonl) · [Comparador](NOMADE_COMPARAR_01_8.html)']
    (D.parent/'NOMADE_GRAPHICS_BENCHMARK.md').write_text('\n'.join(out)+'\n',encoding='utf8')

def verify():
    logs={k:log_text(k) for k in EXPECTED}
    before,after,profiles,gi,long=map(rows,('before','after','profiles','sdfgi','session_1'))
    assert len(before)==len(after)==16 and len(profiles)==15 and len(gi)==1 and gi[0]['gi']
    assert len(long)>=31 and long[-1]['seconds']>=900 and long[-1]['steps']>0 and long[-1]['splashes']>0
    assert max(x['max_particles'] for x in long)<=440
    high=rows('session_2')
    assert len(high)>=31 and high[-1]['seconds']>=900 and high[-1]['steps']>0 and high[-1]['splashes']>0
    assert high[-1]['reflection']>0 and all(x['tier']==2 and x['max_particles']<=440 for x in high)
    for series in (long,high):
        assert all(0<b['seconds']-a['seconds']<31 and a['frames']<b['frames'] for a,b in zip(series,series[1:]))
        assert all(x['viewport']==[1920,1080] and x['forest']['active'] and x['reborn']['active'] for x in series)
    hashes={}
    for i,(a,b) in enumerate(zip(before,after)):
        assert i==a['view'] and b['graphics']==2
        compare(a,b)
    for s in ('before','after'):
        for i in range(17):png(s,i,hashes)
    assert after[8]['reflection_active'] and after[8]['reflection_frames']>0
    assert 4 in after[14]['emitters'] and 3 in after[13]['emitters'] and {0,1,2}<=set(after[12]['emitters'])
    for x in profiles:
        i=x['view']
        compare(before[i],x,repeat=True)
        png('profiles/'+str(x['graphics']),i,hashes)
        if i==8:assert x['reflection_active']==(x['graphics']>=2)
    compare(before[5],gi[0],repeat=True)
    png('sdfgi',5,hashes)
    for k in ['extras','lighting']:
        assert len(rows(k))==5
        for x in rows(k):png(k,x['view'],hashes)
    with Image.open(SHOTS/'after/mirror.png') as im:
        assert im.size==(576,324) and np.asarray(im).std()>5
    for i in range(17):
        assert hashes[f'docs/screenshots/01_8/before/{i:02d}.png']!=hashes[f'docs/screenshots/01_8/after/{i:02d}.png']
    archive='\n\n'.join('===== '+k+' =====\n'+v for k,v in logs.items())+'\n'
    (D/'validation.txt').write_text(archive,encoding='utf8')
    (D/'images.json').write_text(json.dumps(hashes,indent=2)+'\n',encoding='utf8')
    report(before,after,profiles,gi,long,logs)
    print('PASS 01.8',len(hashes),'PNGs, 17 pairs, 5 profiles, two 15 min sessions and real Godot logs')

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--godot')
    parser.add_argument('--verify-only',action='store_true')
    parser.add_argument('--reuse-session',action='store_true')
    args=parser.parse_args()
    if args.verify_only:
        from check_graphics_018 import verify as offline
        offline()
    else:
        if not args.godot:parser.error('Specify --godot or --verify-only')
        engine=[args.godot,'--path',str(ROOT)]
        execute('offline',[sys.executable,'-B','tools/check_graphics_018.py'])
        execute('cleanimport',engine+['--headless','--recovery-mode','--import'])
        for label,test in [('ecology','ecology_018'),('plugin','validate_world_editor')]:
            execute(label,engine+['--headless','--script','res://tests/'+test+'.gd','--quit-after','1000'])
        def gpu(label,test,*args):
            execute(label,engine+['--rendering-method','forward_plus','--borderless','--resolution','1920x1080','--position','0,0','--script','res://tests/'+test+'.gd','--quit-after','110000','--',*args])
        for label,test in [('reborn','validate_nomade_017'),('forest','validate_forest_017a'),('runtime','runtime_018')]:
            gpu(label,test)
        gpu('editor_after','editor_018','after')
        gpu('after','graphics_018','after','tier=2','--measure')
        gpu('extras','graphics_018','extras','tier=2','--extras')
        gpu('lighting','graphics_018','lighting','tier=3','ids=9,10,14,18,21','--extras')
        gpu('profiles','graphics_018','profiles','--profiles','--measure')
        gpu('sdfgi','graphics_018','sdfgi','tier=3','ids=5','--nomade-sdfgi','--measure')
        if not args.reuse_session:
            for t in ('1','2'):gpu('session_'+t,'explore_018','900',t)
    verify()
if __name__=='__main__':main()
