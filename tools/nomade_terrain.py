"""Empacota os canais físicos de fontes CC0 e cria o sub-bosque visual do Nômade.

Sem argumentos, apenas confere os materiais distribuídos. Para reproduzir o
processo use --build DIRETORIO_DE_CACHE [--fetch]. Não escreve em generated/.
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
import tempfile
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'assets/nomade/terrain'
VEG = ROOT / 'generated/vegetation/v001/nomade'
SIZE = 2048
SEED = 12001
# Ordem de cada array, cor média sRGB desejada e intervalo de rugosidade.
# O contraste e os detalhes espaciais provêm de cada conjunto de mapas.
PACKS = {
    'grove': [
        ('brown_mud_dry', (134, 104, 75), .60, .99),
        ('brown_mud', (96, 75, 55), .38, .73),
        ('forest_ground_05', (97, 73, 53), .56, .98),
        ('leafy_grass', (118, 135, 68), .68, .99),
        ('roots', (114, 88, 61), .56, .98),
        ('forest_floor', (134, 99, 64), .53, .96),
    ],
    'shore': [
        ('brown_mud_rocks_01', (124, 104, 80), .46, .98),
        ('sand_03', (213, 192, 155), .71, .99),
        ('damp_sand', (155, 129, 94), .32, .66),
        ('rock_face_04', (118, 115, 108), .51, .98),
        ('mossy_rock', (108, 110, 88), .57, .98),
        ('mud_forest', (83, 64, 42), .35, .65),
    ],
}
SOURCES = json.loads((DEST / 'sources.json').read_bytes())


def digest(data):
    return hashlib.sha256(data).hexdigest()


def read_map(cache, key, channel, fetch):
    src = SOURCES[key][channel]
    path = cache / f'{key}_{channel}.jpg'
    url = src['url']
    if not path.is_file() and fetch:
        if not url.startswith(f'https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/{key}/'):
            raise ValueError(url)
        req = urllib.request.Request(url, headers={'User-Agent': 'ProjetoThais/01.6'})
        with urllib.request.urlopen(req, timeout=60) as stream:
            data = stream.read(16 * 1024 * 1024)
        if digest(data) != src['sha256']:
            raise ValueError(f'SHA-256 divergente no download de {url}')
        path.write_bytes(data)
    data = path.read_bytes()
    if digest(data) != src['sha256']:
        raise ValueError(f'SHA-256 divergente em {path}')
    with Image.open(io.BytesIO(data)) as src_image:
        if src_image.size != (SIZE, SIZE):
            raise ValueError(path)
        mode = 'L' if channel == 'Displacement' else 'RGB'
        return np.asarray(src_image.convert(mode), dtype=np.float32) / 255


def rgba(*channels):
    packed = np.stack(channels, axis=-1)
    return Image.fromarray(np.uint8(np.round(255 * np.clip(packed, 0, 1))))


def scan(cache, desc, fetch):
    key, target, rmin, rmax = desc
    print('Poly Haven', key, flush=True)
    rgb, normal, arm, height = (read_map(cache, key, name, fetch)
                                for name in ('Diffuse', 'nor_gl', 'arm', 'Displacement'))
    # Ganho por canal em sRGB, mantendo contraste local e evitando estouros.
    for i in range(3):
        plane = rgb[:, :, i]
        level = target[i] / 255.
        plane[:] = (plane - plane.mean()) * min(level / plane.mean(), 1.28) + level
    # Compara alturas relativas, mesmo que o zero da fotogrametria varie.
    height = (height - height.mean()) * (.165 / max(.02, height.std())) + .5
    # O eixo V do terreno cresce para +Z. A fonte usa Y positivo para cima.
    xy = normal[:, :, :2]
    xy -= xy[::4, ::4].mean(axis=(0, 1))
    xy[:, :, 1] *= -1
    xy += .5
    rough = rmin + (rmax - rmin) * arm[:, :, 1]
    return (rgba(*rgb.transpose(2, 0, 1), height),
            rgba(xy[:, :, 0], xy[:, :, 1], arm[:, :, 0], rough))


def field(rng, side, frequency):
    data = rng.standard_normal((frequency, frequency), dtype=np.float32)
    smooth = zoom(data, side / frequency, order=3, grid_mode=True, mode='grid-wrap')
    return (smooth - smooth.mean()) / smooth.std()


def ecology():
    """Máscara RGBA compartilhada com a grama. Uma leitura dos registros LOD0."""
    index = json.loads((VEG / 'index.json').read_bytes())
    data = np.fromfile(VEG / 'instances.bin', dtype='<f4').reshape((-1, 7))
    assert index['record_width'] == 7 and len(data) == index['records']
    size = 1024
    rng = np.random.default_rng(SEED)
    trunks, canopy, stones = np.zeros((3, size, size), np.float32)
    x = ((np.arange(size) + .5) / size - .5) * 600
    z = ((np.arange(size) + .5) / size - .5) * 500

    def imprint(cx, cz, sigma, layer, accumulate=False):
        xs = slice(*np.searchsorted(x, [cx - sigma*3, cx + sigma*3]))
        zs = slice(*np.searchsorted(z, [cz - sigma*3, cz + sigma*3]))
        d2 = (x[xs] - cx)**2 + (z[zs, None] - cz)**2
        w = np.exp(-.5 * d2 / sigma**2)
        if accumulate:
            layer[zs, xs] += w
        else:
            np.maximum(w, layer[zs, xs], out=layer[zs, xs])

    for name, groups in index['index'].items():
        if not name.endswith('_0_coarse'):
            continue
        for species in ('oak', 'pine', 'rock'):
            start, count = groups.get(species, (0, 0))
            for px, _, pz, yaw, scale, _, _ in data[start:start+count]:
                if species == 'rock':
                    imprint(px, pz, 1.45 * scale, stones)
                else:
                    imprint(px, pz, (1.8 if species == 'oak' else 1.27)*scale, trunks)
                    width = (6.0 if species == 'oak' else 4.4)*scale
                    imprint(px + np.cos(yaw), pz + np.sin(yaw), width, canopy, True)

    # Formas de dossel sobrepostas e bordas irregulares, sem recortes de disco.
    canopy = (1 - np.exp(-canopy * 1.32)) * (1 + .09 * field(rng, size, 124))
    cover = (.73 + .11 * field(rng, size, 27) + .14 * field(rng, size, 85)
             + .091 * field(rng, size, 238) + .055 * field(rng, size, 691)
             - .32 * canopy - .55 * trunks - .42 * stones)
    # Solo exposto em torno do marco da fogueira, com contorno assimétrico.
    u = x + 62.5
    v = z[:, None] - 23.4375
    cover -= .60 * np.exp(-((u - v*.35)**2 / 122 + v**2 / 48))
    return rgba(trunks, canopy, stones, cover)


def moss():
    """Relevo periódico de almofadas com rosetas de folíolos curtos."""
    rng = np.random.default_rng(SEED + 1)
    center = rng.uniform(0, SIZE, (45000, 2))
    tree = cKDTree(center, boxsize=SIZE)
    phase = rng.uniform(0, 2*np.pi, len(center))
    fine = np.empty((SIZE, SIZE), np.float32)
    for y in range(0, SIZE, 64):
        coords = np.mgrid[y:y+64, :SIZE].reshape(2, -1).T
        dist, idx = tree.query(coords)
        delta = (coords - center[idx] + SIZE/2) % SIZE - SIZE/2
        angle = np.arctan2(delta[:, 0], delta[:, 1])
        tips = .5 + .5 * np.cos(6 * angle + phase[idx] + .27 * dist)
        fine[y:y+64] = (np.exp(-(dist/4.4)**2) * (.36 + .64*tips)).reshape(64, SIZE)
    cushion = field(rng, SIZE, 24) + .59 * field(rng, SIZE, 84)
    clumps = field(rng, SIZE, 218)
    coarse = .5 + .45 * np.tanh(cushion*.85 + clumps*.34)
    height = .05 + .64 * coarse + .31 * fine
    relief = gaussian_filter(height, .55, mode='wrap')
    dx = (np.roll(relief, 1, axis=1) - np.roll(relief, -1, axis=1)) * 3.3
    dy = (np.roll(relief, 1, axis=0) - np.roll(relief, -1, axis=0)) * 3.3
    scale = .5 / np.sqrt(1 + dx*dx + dy*dy)
    cavity = np.maximum(gaussian_filter(relief, 5, mode='wrap') - relief, 0)
    ao = .78 + .21 * coarse - cavity * 1.31
    t = .43 * coarse + .55 * fine + .12 * np.tanh(clumps)
    return (rgba(.20 + .36*t, .26 + .38*t, .14 + .12*t, height),
            rgba(.5 + dx*scale, .5 + dy*scale, ao, .82 + .12*coarse + .06*fine))


def save(image, path, as_array=False, linear=False, mask=False):
    image.save(path, compress_level=2)
    settings = DEST / (path.name + '.import')
    if settings.exists():
        return  # Preserva o UID atribuído pelo editor.
    importer = '2d_array_texture' if as_array else 'texture'
    resource = 'CompressedTexture2DArray' if as_array else 'CompressedTexture2D'
    params = ('slices/horizontal=3\nslices/vertical=2' if as_array else
              'compress/normal_map=2\nprocess/fix_alpha_border=false\n'
              'process/premult_alpha=false\ndetect_3d/compress_to=0')
    config = f'''[remap]

importer="{importer}"
type="{resource}"

[params]

compress/mode={0 if mask else 2}
compress/high_quality={str(not mask).lower()}
compress/channel_pack={int(linear)}
mipmaps/generate={str(not mask).lower()}
{params}
'''
    settings.write_text(config, encoding='utf-8')


def build(cache, fetch):
    cache = cache.resolve()
    if ROOT == cache or ROOT in cache.parents:
        raise ValueError('O cache deve ficar fora do projeto Godot.')
    cache.mkdir(parents=True, exist_ok=True)
    # O PNG só fica visível para o importador após o último byte.
    with tempfile.TemporaryDirectory(dir=DEST, prefix='.build_') as temp:
        temp = Path(temp)
        save(ecology(), temp / 'ecology.png', mask=True)
        (temp / 'ecology.png').replace(DEST / 'ecology.png')
        for name, layers in PACKS.items():
            color = Image.new('RGBA', (SIZE*3, SIZE*2))
            props = Image.new('RGBA', color.size)
            for i, desc in enumerate(layers):
                ch, nr = scan(cache, desc, fetch)
                origin = ((i % 3)*SIZE, (i // 3)*SIZE)
                color.paste(ch, origin)
                props.paste(nr, origin)
            save(color, temp / (name + '_ch.png'), True)
            save(props, temp / (name + '_nr.png'), True, True)
        ch, nr = moss()
        save(ch, temp / 'moss_ch.png')
        save(nr, temp / 'moss_nr.png', linear=True)
        for png in temp.glob('*.png'):
            png.replace(DEST / png.name)
    files = sorted(DEST.glob('*.png'))
    hashes = {p.name: digest(p.read_bytes()) for p in files}
    for path in (VEG / 'index.json', VEG / 'instances.bin'):
        hashes[path.relative_to(ROOT).as_posix()] = digest(path.read_bytes())
    (DEST / 'checksums.json').write_text(json.dumps(hashes, indent=2)+'\n', encoding='utf-8')


def verify():
    files = json.loads((DEST / 'checksums.json').read_bytes())
    assert len(files) == 9
    for name, sha in files.items():
        p = (ROOT if name.startswith('generated/') else DEST) / name
        assert digest(p.read_bytes()) == sha, name
    with Image.open(DEST / 'ecology.png') as mask:
        assert mask.size == (1024, 1024) and mask.mode == 'RGBA'
        assert all(hi-lo > 128 for lo, hi in mask.getextrema())
    for group, count in (('grove', 6), ('shore', 6), ('moss', 1)):
        for suffix in ('ch', 'nr'):
            png = DEST / f'{group}_{suffix}.png'
            settings = Path(str(png)+'.import').read_text()
            assert 'mipmaps/generate=true' in settings and 'compress/mode=2' in settings
            if count > 1:
                assert '2d_array_texture' in settings and 'slices/horizontal=3' in settings
            with Image.open(png) as image:
                assert image.mode == 'RGBA'
                assert image.size == ((SIZE, SIZE) if count == 1 else (3*SIZE, 2*SIZE))
                for i in range(count):
                    x, y = i % 3 * SIZE, i // 3 * SIZE
                    tile = image.crop((x, y, x+SIZE, y+SIZE))
                    assert all(hi > lo for lo, hi in tile.getextrema())
                    if suffix == 'nr':
                        xy = np.asarray(tile)[::8, ::8, :2].mean(axis=(0, 1))
                        assert np.all(np.abs(xy - 127.5) < 3)
            print(f'PASS {group}_{suffix}: {count} x {SIZE} x {SIZE} RGBA')
    print('PASS SHA-256, ecology RGBA, sidecar v001, 13 materiais com mipmaps configurados')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--build', type=Path, help='cache local das fontes, fora do projeto')
    parser.add_argument('--fetch', action='store_true', help='baixar fontes ausentes da Poly Haven')
    options = parser.parse_args()
    if options.build:
        build(options.build, options.fetch)
    verify()
