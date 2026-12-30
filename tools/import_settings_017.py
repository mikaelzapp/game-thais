"""Prepare import settings for the new library, leaving UIDs to the editor."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'assets/nomade'
templates=root/'processed/models/grass_medium_01'
for p in (root/'reborn').glob('*/*'):
    if p.suffix not in ['.glb','.png']: continue
    target=Path(str(p)+'.import')
    if target.exists():continue
    is_scene=p.suffix=='.glb'
    channel='normal' if p.stem.endswith('_normal') else 'color'
    src=templates/('lod0.glb.import' if is_scene else f'grass_medium_01_{channel}.png.import')
    settings=src.read_text().split('[params]')[1]
    if not is_scene and ('rock' in p.name or 'leafy' in p.name or not p.stem.endswith('_color')):
        settings=settings.replace('preserve_alpha_test_coverage=true','preserve_alpha_test_coverage=false').replace('fix_alpha_border=true','fix_alpha_border=false')
    kind='scene' if is_scene else 'texture'
    target.write_text('[remap]\nimporter="'+kind+'"\n\n[params]'+settings,encoding='utf8')
