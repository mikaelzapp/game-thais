import sys, unittest, tempfile, hashlib, json, io, struct
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import import_nomade_assets as a

def row(name,data=b'fixture',include=None):
    r={'url':'https://dl.polyhaven.org/file/'+name,'size':len(data),'md5':hashlib.md5(data).hexdigest()}
    if include is not None:r['include']=include
    return r
class TestNomade(unittest.TestCase):
    def test_manifest_exact(self):
        m=a.get_manifest();self.assertEqual(len(m['assets']),17);self.assertEqual({x['id'] for x in m['assets']},a.ALLOWED)
    def test_unknown_manifest(self):
        m=a.get_manifest();m['assets'][-1]['id']='forbidden';
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/'m.json';a.write(p,m)
            with patch.object(a,'MAN',p),self.assertRaises(ValueError):a.get_manifest()
    def test_resolution(self):
        d={'gltf':{'1k':{'gltf':row('a.gltf')},'2k':{'gltf':row('b.gltf')},'4k':{'gltf':row('c.gltf')}}}
        self.assertEqual(a.select(d,'2k')[0],'2k');self.assertEqual(a.select(d,'1k')[0],'1k')
        with self.assertRaises(ValueError):a.select({'gltf':{'4k':d['gltf']['4k']}},'2k')
    def test_include(self):
        name,files=a.plan(row('a.gltf',include={'textures/a.jpg':row('a.jpg'),'a.bin':row('a.bin')}));self.assertEqual(name,'a.gltf');self.assertEqual(set(files),{'a.gltf','textures/a.jpg','a.bin'})
    def test_bad_paths(self):
        for path in ('../x','x/../../a','/root','C:/x','x\\bad','CON.png','%2e%2e/a','a:alternate'):
            with self.subTest(path=path),self.assertRaises(ValueError):a.plan(row('a.gltf',include={path:row('a.jpg')}))
    def test_duplicate_case(self):
        with self.assertRaises(ValueError):a.plan(row('a.gltf',include={'Textures/X.jpg':row('a.jpg'),'textures/x.jpg':row('b.jpg')}))
    def test_urls(self):
        for u in ('http://dl.polyhaven.org/a','https://dl.polyhaven.org.evil/a','https://evil@dl.polyhaven.org/a','https://localhost/a'):
            with self.assertRaises(ValueError):a.url_ok(u)
    def test_missing_hash(self):
        r=row('a.glb');del r['md5'];
        with self.assertRaises(ValueError):a.plan(r)
    def test_cache_and_hash(self):
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/'a.glb';data=b'fixture';r=row('a.glb',data)
            with patch.object(a,'request',return_value=io.BytesIO(data)) as req:
                a.fetch(r,p);a.fetch(r,p);self.assertEqual(req.call_count,1);self.assertEqual(p.read_bytes(),data)
    def test_gltf_dependency(self):
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/'a.gltf';p.write_text(json.dumps({'buffers':[{'uri':'../bad.bin'}]}))
            with self.assertRaises(ValueError):a.validate_gltf(p)
            p.write_text(json.dumps({'images':[{'uri':'x.jpg'}]}));
            with self.assertRaises(ValueError):a.validate_gltf(p)
            (p.parent/'x.jpg').write_bytes(b'x');a.validate_gltf(p)
    def test_glb_external_dependency(self):
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/'a.glb';data=json.dumps({'images':[{'uri':'../bad.jpg'}]}).encode();data+=b' ' *((-len(data))%4);p.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(data))+struct.pack('<I4s',len(data),b'JSON')+data)
            with self.assertRaises(ValueError):a.validate_gltf(p)
    def test_zip_allowlist(self):
        import zipfile
        def read(names):
            buf=io.BytesIO()
            with zipfile.ZipFile(buf,'w') as z:
                for name in names:z.writestr(name,b'fixture')
            with zipfile.ZipFile(buf) as z:return a.safe_zip_members(z,'fern_02')
        valid=['fern_02_1k.blend','textures/fern_02_diff_1k.jpg']
        self.assertEqual(len(read(valid)),2)
        for bad in ('../test','texture.exe','textures/fern_02_diff_1k.JPG','x_1k.blend','fern_02_8k.blend','textures/fern_02_1k.py'):
            with self.subTest(name=bad), self.assertRaises(ValueError):read(valid+[bad])

    def test_all_models(self):
        m=a.get_manifest()
        self.assertEqual({e['id'] for e in m['assets'] if e['status']=='processed'},set(a.MODELS))
        for e in m['assets']:
            if e['id'] in a.MODELS:
                self.assertEqual([r['lod'] for r in e['lods']],list(range(4)))

    def test_real_terrain(self):
        m=a.get_manifest();a.verify(m)
        self.assertEqual(sum(x['status']=='imported' for x in m['assets']),3)
        self.assertEqual({tuple(x['resolution']) for x in m['assets'] if x['id'] in a.TERRAIN},{(1024,512),(1024,1024)})
if __name__=='__main__':unittest.main(verbosity=2)
