"""Verify the fixed-camera matrix and summarize it as Markdown (standard library)."""
import argparse
import csv
import json
import math
import re
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1]
SCENES = {11: 'Coníferas', 1: 'Clareira', 4: 'Lago', 7: 'Panorama'}
PROFILES = {-1: '01.6 + PBR', 0: 'Baixa', 1: 'Média', 2: 'Alta', 3: 'Ultra'}
MIB = 1024 ** 2


def check(condition, message):
    if not condition:
        raise ValueError(message)


def read_rows(folder):
    log = (folder / 'benchmark.log').read_text(encoding='utf8')
    check('FINISHED benchmark failed=false' in log and 'ERROR:' not in log, 'Execution failed or incomplete')
    check('Forward+' in log and 'texture (1920.0, 1080.0)' in log, 'Wrong renderer or resolution')
    rows = [json.loads(line) for line in (folder / 'benchmark.jsonl').read_text(encoding='utf8').splitlines()]
    keys = [(i, p) for i in SCENES for p in (PROFILES if i == 11 else [-1, 1])]
    expected = {(i, p, t) for i, p in keys for t in range(3)}
    check(len(rows) == len(expected) and {(r['point'], r['profile'], r['trial']) for r in rows} == expected,
          'Missing or duplicate trial')
    poses = {}
    for r in rows:
        i, p = r['point'], r['profile']
        check(r['duration_s'] >= 10 and 0 < r['median_ms'] <= r['p95_ms'] and
              math.isclose(r['mean_fps'], r['frames'] / r['duration_s']), 'Invalid timing')
        for c in (r['start'], r['end']):
            pose = (r['camera'], c['position'], c['camera_rotation'], c['light'])
            check(poses.setdefault(i, pose) == pose, f'Changed pose at {i}')
            check(c['viewport'] == [1920, 1080] and c['official_assets'] == (p >= 0) and
                  c['nomade_quality'] == (p if p >= 0 else 1) and not c['nomade_baseline'] and
                  c['nomade_foliage'] and c['quality'] == 1 and c['nomade_mode'] == 0 and
                  all(c[k] for k in ('vegetation', 'tufts', 'carpet', 'refinement')), 'Invalid comparison')
            check(all(c['pending_' + k] == 0 for k in ('carpet', 'micrograss', 'vegetation', 'terrain')),
                  'Streaming in progress')
    return rows, keys, log


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--folder', type=Path, default=ROOT / 'docs/01_6_1')
    ap.add_argument('--context', default='')
    ap.add_argument('--out', type=Path, help='Write a new Markdown file. Default is stdout.')
    args = ap.parse_args()
    rows, keys, log = read_rows(args.folder)
    lines = ['# Desempenho do Nômade · 01.6.1', '',
             log.splitlines()[0].split(' - https')[0] + ' · ' + log.splitlines()[1].split('Using Device #0: ')[-1],
             '', args.context, '',
             'Forward+ em Vulkan, 1920×1080, janela sem bordas, VSync desligado e qualidade global média. '
             'A referência usa os modelos 01.6 com o mesmo solo PBR do Nômade e qualidade local média. '
             'O perfil local muda apenas na série de coníferas. As medições usam a cena de inspeção com câmera fixa e HUD oculto.',
             '',
             f'Foram validadas {len(rows)} amostras, {sum(r["frames"] for r in rows)} quadros e '
             f'{sum(r["duration_s"] for r in rows):.2f} s medidos. Cada combinação teve três ensaios de pelo menos 10 s '
             'após a estabilização das filas e um segundo de aquecimento. Câmera e luz coincidem por ponto. '
             'As quatro filas estavam vazias nos dois extremos de cada medição.',
             '',
             '## Tempo entre quadros',
             '',
             'Cada ensaio divide os quadros pelo tempo real transcorrido. Os tempos usam o intervalo entre sinais de fim de desenho. '
             'As três últimas colunas resumem as três execuções pela mediana. O p95 é expresso em milissegundos por quadro.',
             '',
             '| Vista | Perfil | FPS 1 | FPS 2 | FPS 3 | FPS | p50 ms | p95 ms |',
             '|---|---|---:|---:|---:|---:|---:|---:|']
    rendering, counts = [], []
    for i, p in keys:
        group = sorted([r for r in rows if (r['point'], r['profile']) == (i, p)], key=lambda r: r['trial'])
        def mid(k):
            return median(r[k] if k in r else r['end'][k] for r in group)
        label = f'| {SCENES[i]} | {PROFILES[p]} | '
        lines.append(label + ' | '.join(f'{r["mean_fps"]:.1f}' for r in group) +
                     f' | {mid("mean_fps"):.1f} | {mid("median_ms"):.2f} | {mid("p95_ms"):.2f} |')
        rendering.append(label + ' | '.join(f'{mid(k):.0f}' for k in ('draw_calls', 'rendered_primitives', 'chunks')) +
                         f' | {mid("vram_bytes")/MIB:.1f} | {mid("static_ram_bytes")/MIB:.1f} |')
        counts.append(label + ' | '.join(f'{mid(k):.0f}' for k in (
            'decor', 'tufts', 'carpet_blades', 'terrain_triangles', 'decor_triangles', 'tuft_triangles', 'carpet_triangles')) + ' |')
    lines += ['', '## Renderização e memória', '',
              'Medianas dos contadores globais do Godot ao fim de cada ensaio. Primitivas renderizadas podem incluir múltiplas passagens. '
              'A RAM estática mede alocações monitoradas pelo motor. A referência mantém o banco carregado para a alternância F8.',
              '', '| Vista | Perfil | Draw calls | Primitivas | Chunks | VRAM MiB | RAM estática MiB |',
              '|---|---|---:|---:|---:|---:|---:|', *rendering, '']
    ws = args.folder / 'working_set.log'
    pid = re.search(r'PID (\d+) size', log).group(1)
    if ws.exists():
        with ws.open(encoding='utf-8-sig') as f:
            samples = [s for s in csv.DictReader(f) if s['pid'] == pid]
        if samples:
            peak = max(int(s['peak_working_set_bytes']) for s in samples)
            lines += [f'O Windows registrou pico de {peak/MIB:.1f} MiB de memória residente do processo '
                      f'{pid} durante o acompanhamento ({len(samples)} leituras). [Amostras do processo](01_6_1/working_set.log).', '']
    lines += ['## Instâncias e triângulos ativos', '',
              'Contadores da cena em streaming, incluindo o entorno. Os números da primeira seção medem o desenho efetivo. '
              'Cada instância de tapete pode conter várias lâminas de grama.',
              '', '| Vista | Perfil | Flora | Tufos | Tapete | Tri. solo | Tri. flora | Tri. tufos | Tri. tapete |',
              '|---|---|---:|---:|---:|---:|---:|---:|---:|', *counts, '',
              'O alvo de 60 FPS em média deve ser avaliado por vista. Cenas paradas não medem travessias longas nem o custo da primeira importação. '
              'A variação do tempo de quadro aparece nas três medições e no p95.',
              '', '[Registros individuais](01_6_1/benchmark.jsonl) · [Log do motor](01_6_1/benchmark.log) · '
              '[Código da medição](../tests/nomade_capture.gd) · [Comparar vistas](NOMADE_COMPARAR_01_6_1.html)', '']
    report = '\n'.join(lines)
    if args.out:
        with args.out.open('x', encoding='utf8') as f:
            f.write(report)
    else:
        print(report)


if __name__ == '__main__':
    main()
