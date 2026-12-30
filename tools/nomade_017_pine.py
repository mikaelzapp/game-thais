"""Pack the two large bark slots and the existing crown atlas for the 01.7 close pine."""
from pathlib import Path
from PIL import Image
import numpy as np
import json,hashlib

root=Path(__file__).resolve().parents[1]/'assets/nomade'
src=root/'source/polyhaven/pine_tree_01'
receipt=json.loads((src/'receipt.json').read_text(encoding='utf8'))
out=root/'reborn/pine_tree_01'
out.mkdir(exist_ok=True)
maps={}
for name in ('bark','trunk_a','twig'):
    def load(tag):
        key=f'textures/pine_tree_01_{name}_{tag}_2k.png'
        path=src/key
        assert hashlib.sha256(path.read_bytes()).hexdigest()==receipt['files'][key]
        im=Image.open(path)
        assert im.size==(2048,2048)
        if im.mode.startswith('I;16'):
            im=Image.fromarray(np.rint(np.asarray(im)/257.).astype('uint8'))
        return im.convert('RGB')
    color=load('diff')
    if name=='twig':color.putalpha(load('alpha').getchannel(0))
    normal=load('nor_gl')
    rough=load('rough').getchannel(0)
    for key,im in [('color',color),('normal',normal),('rough',rough)]:
        path=out/f'{name}_{key}.png'
        im.save(path,compress_level=2)
        maps[path.name]=hashlib.sha256(path.read_bytes()).hexdigest()
(out/'receipt.json').write_text(json.dumps(maps,indent=2)+'\n')
print('PASS 2K near pine',len(maps))