"""Confirm 14 matched positions, physical coverage logs and the actual graphical evidence."""
from pathlib import Path
from PIL import Image
import json
import hashlib

ROOT=Path(__file__).resolve().parents[1]
LOG=ROOT/'docs/01_7'
SHOTS=ROOT/'docs/screenshots/01_7'
VIEWS={4:'Margem',7:'Panorama',9:'Grama',10:'Floresta'}


def records(series):
    log=(LOG/(series+'.log')).read_text(encoding='utf8')
    assert 'Forward+' in log and 'ERROR:' not in log and 'WARNING:' not in log and f'FINISH {series} failed=false' in log
    rows=[json.loads(line) for line in (LOG/(series+'.jsonl')).read_text(encoding='utf8').splitlines()]
    assert len(rows)==14
    for i,r in enumerate(rows):
        assert r['view']==i and r['viewport']==[1920,1080] and r['stable']
        assert r['official_assets'] and r['nomade_quality']==1 and r['quality']==1 and not r['nomade_baseline']
        assert not any(v for k,v in r.items() if k.startswith('pending_'))
        if series=='reborn':
            assert r['revision']=='01.7' and r['reborn']['active'] and r['reborn']['pending']==0
        else:assert r['revision']=='01.6.1' and not r.get('reborn',{}).get('active',False)
        if i in VIEWS:
            assert r['duration']>=5 and abs(r['fps']-r['frames']/r['duration'])<.001 and r['p95_ms']>0
    return rows


def check():
    images={}
    def image(path,size):
        with Image.open(path) as im:
            assert im.format=='PNG' and im.size==size and max(b-a for a,b in im.convert('RGB').getextrema())>35
        images[path.relative_to(ROOT).as_posix()]=hashlib.sha256(path.read_bytes()).hexdigest()
    pairs=list(zip(records('before'),records('reborn')))
    for i,(old,new) in enumerate(pairs):
        for k in ['camera','light','position','viewport','nomade_mode','quality','nomade_quality']:
            assert old[k]==new[k],(i,k)
        for folder in ['before','reborn']:
            image(SHOTS/folder/f'{i:02d}.png',(1920,1080))
    assert len(set(images.values()))==28
    print('PASS 14 pairs with matching camera, light and profile, empty queues at 1920x1080')
    models=json.loads((ROOT/'resources/nomade/reborn/manifest_017.json').read_text())['assets']
    for aid,e in models.items():
        if not e['variants']:image(SHOTS/'gallery'/(aid+'.png'),(640,360))
        for v in e['variants']:image(SHOTS/'gallery'/(v['name']+'.png'),(2560,360))
    g=(LOG/'gallery_final.log').read_text(encoding='utf8')
    assert 'GALLERY PASS 119' in g and 'ERROR:' not in g and 'WARNING:' not in g
    assert len(images)==60
    (LOG/'images.sha256').write_text(''.join(f'{h}  {p}\n' for p,h in images.items()))
    print('PASS 116 model and 3 material views in 32 additional PNGs')
    table=['# Medições gráficas · Nômade 01.7','',
           'Godot 4.8 Forward+ em Vulkan na RTX 4050 Laptop. A série de referência usa a biblioteca 01.6.1. Ambas as séries usam resolução de 1920×1080, perfil médio, VSync desligado, câmeras fixas e filas vazias. Cada linha representa uma janela de pelo menos cinco segundos por versão, após estabilização. O tempo de quadro p95 inclui os intervalos entre finais de desenho.','',
           '| Vista | FPS antes | FPS 01.7 | Variação | p95 antes / 01.7 (ms) | Chamadas 01.7 | Primitivas 01.7 | VRAM 01.7 (MiB) |',
           '|---|---:|---:|---:|---:|---:|---:|---:|']
    for i,name in VIEWS.items():
        a,b=pairs[i]
        line=(f'| {name} | {a["fps"]:.1f} | {b["fps"]:.1f} | {100*(b["fps"]/a["fps"]-1):+.1f}% | '
              f'{a["p95_ms"]:.2f} / {b["p95_ms"]:.2f} | {b["draw_calls"]:.0f} | {b["rendered_primitives"]:.0f} | {b["vram_bytes"]/1048576:.1f} |')
        print(line)
        table.append(line)
    table+=['','As séries foram feitas em momentos distintos na mesma máquina. A variação de carga externa pode afetar os resultados. As vistas fixas cobrem a ilha nos pontos indicados. O primeiro carregamento, travessias longas e o desempenho em outras máquinas exigem medições próprias. Os contadores de primitivas incluem passagens adicionais, e a VRAM é a informada pelo motor.',
            '','[Antes](01_7/before.jsonl) · [Depois](01_7/reborn.jsonl) · [Comparador](NOMADE_COMPARAR_01_7.html) · [Hashes dos PNGs](01_7/images.sha256)','']
    # Keep the offline viewer consistent when new photos are measured.
    viewer=ROOT/'docs/NOMADE_COMPARAR_01_7.html'
    if viewer.exists():
        text=viewer.read_text(encoding='utf8')
        start=text.index('<div class="metrics">')
        end=text.index('</div>',start)
        cards=['<div class="metrics">']
        for i,label in [(4,'Margem do lago'),(7,'Panorama'),(9,'Grama'),(10,'Coníferas')]:
            a,b=pairs[i]
            old=f'{a["fps"]:.1f}'.replace('.',',')
            new=f'{b["fps"]:.1f}'.replace('.',',')
            cards.append(f'<section><small>{label}</small><strong>{new} FPS</strong><span>01.6.1 · {old} FPS</span></section>')
        viewer.write_text(text[:start]+'\n'.join(cards)+'\n'+text[end:],encoding='utf8')
    if (LOG/'route.jsonl').exists():
        table+=['## Travessia com carregamento em movimento','',
                'A câmera percorreu a margem, o bosque e o campo em voo livre durante 14,7 segundos em cada configuração. O teste usa a cena de inspeção com a física do jogador desligada. Em cada execução a primeira passagem usa F9 desativado e a segunda usa Reborn. Inclui as trocas de LOD durante o deslocamento. Cada linha é uma passagem, sujeita à variação de carga do equipamento.','',
                '| Série | Versão | Quadros | FPS | p95 (ms) | p99 (ms) | Máximo (ms) | Acima de 33,33 ms |',
                '|---|---|---:|---:|---:|---:|---:|---:|']
        for name,label in [('route_pre','Antes de distribuir as atualizações'),('route','Final')]:
            file=LOG/(name+'.jsonl')
            if not file.exists():continue
            rows=[json.loads(s) for s in file.read_text().splitlines()]
            assert [r['reborn'] for r in rows]==[False,True]
            for r in rows:
                assert r['resolution']=='(1920, 1080)' and r['quality']==1 and 14.7<=r['seconds']<15
                assert abs(r['fps']-r['frames']/r['seconds'])<.001 and 0<r['p95_ms']<=r['p99_ms']<=r['max_ms']
                mode='01.7' if r['reborn'] else '01.6.1'
                table.append(f'| [{label}](01_7/{name}.jsonl) | {mode} | {r["frames"]} | {r["fps"]:.1f} | {r["p95_ms"]:.2f} | {r["p99_ms"]:.2f} | {r["max_ms"]:.2f} | {r["above_33ms"]} |')
        print('PASS route data')
    (ROOT/'docs/NOMADE_BENCHMARK_01_7.md').write_text('\n'.join(table),encoding='utf8')


if __name__=='__main__':
    check()
