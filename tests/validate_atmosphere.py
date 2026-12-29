"""Offline validation; does not compile GDScript or shaders."""
from pathlib import Path
import json, hashlib, zipfile, sys, re, subprocess, tempfile
from PIL import Image
import numpy as np
ROOT=Path(__file__).resolve().parents[1]
profile=json.loads((ROOT/'resources/atmosphere.json').read_text());assert len(profile['presets'])==4 and 0<=profile['default']<4
for p in profile['presets']:
 for key in ['sun','ambient','zenith','horizon','haze','cloud_light','cloud_shadow','water_deep','water_shallow']:
  assert re.fullmatch(r'#[0-9a-fA-F]{6}',p[key])
 assert len(p['sun_rotation'])==3 and -.2>p['sun_rotation'][0]>=-90 and 0<p['sun_energy']<3 and 0<p['fog_density']<.001 and 0<=p['cloud_coverage']<=1
print('PASS 4 atmosphere profiles: bounded parameters, colors and sun directions.')
a=ROOT/'assets/atmosphere/cloud_field.png';before=a.read_bytes();im=np.asarray(Image.open(a));assert im.shape==(512,512) and im.std()>15
# Opposite edge jump should be similar to a typical neighbour, not a tile seam.
assert np.mean(abs(im[:,0].astype(float)-im[:,-1]))<4*np.mean(abs(np.diff(im.astype(float),axis=1)))
assert np.mean(abs(im[0].astype(float)-im[-1]))<4*np.mean(abs(np.diff(im.astype(float),axis=0)))
subprocess.run([sys.executable,str(ROOT/'tools/generate_atmosphere.py')],check=True);assert a.read_bytes()==before
print('PASS cloud texture 512x512: deterministic bytes and periodic edges.')
for path in ['resources/nordic_sky.gdshader','resources/celestial_mist.gdshader','resources/surface_water.gdshader','resources/terrain_surface.gdshader','resources/vegetation.gdshader']:
 s=(ROOT/path).read_text();assert s.count('{')==s.count('}') and s.count('(')==s.count(')'),path
print('PASS basic shader delimiter checks (not a shader compiler).')
if len(sys.argv)>1:
 with zipfile.ZipFile(sys.argv[1]) as z:
  immutable=['generated/','assets/vegetation/','scripts/island.gd','scripts/terrain_lod.gd','resources/vegetation_profiles.json','resources/vegetation_runtime.json','tools/bake_vegetation.py','tools/refine_hydrology.py']
  names=[n for n in z.namelist() if not n.endswith('/') and any(n.removeprefix('phase01/').startswith(x) for x in immutable)]
  for name in names:
   actual=ROOT/name.removeprefix('phase01/');assert actual.is_file() and hashlib.sha256(actual.read_bytes()).digest()==hashlib.sha256(z.read(name)).digest(),name
  print(f'PASS {len(names)} protected files byte-identical to phase 01.2 (terrain, hydrology, vegetation, core physics/LOD).')
print('PENDING Godot shader compilation, render, physical tests and FPS.')
