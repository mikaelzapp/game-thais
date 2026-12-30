"""Offline unit/integration tests using synthetic archives; NOT ambientCG downloads."""
import io, json, sys, tempfile, unittest, zipfile, shutil
from pathlib import Path
from unittest.mock import patch
from types import SimpleNamespace
from PIL import Image
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import import_ambientcg as acg

def png(im):
    b=io.BytesIO();im.save(b,format='PNG');return b.getvalue()

def fixture(path,missing=None):
    n=2048
    maps={'Color':Image.new('RGB',(n,n),(90,120,65)),'NormalGL':Image.new('RGB',(n,n),(128,180,240)),'NormalDX':Image.new('RGB',(n,n),(128,75,240)),'Roughness':Image.new('L',(n,n),192),'AmbientOcclusion':Image.new('L',(n,n),160),'Displacement':Image.fromarray(np.full((n,n),32768,np.uint16)), 'Opacity':Image.new('L',(n,n),128)}
    with zipfile.ZipFile(path,'w',compression=zipfile.ZIP_DEFLATED) as z:
        for k,im in maps.items():
            if k!=missing:z.writestr('Fixture_2K-PNG_'+k+'.png',png(im))

def asset(aid='Fixture001',res='2K'):
    rows=[{'attribute':f'{res}-{ext}','fileName':f'{aid}_{res}-{ext}.zip','downloadLink':f'https://ambientcg.com/get?file={aid}_{res}-{ext}.zip'} for ext in ('JPG','PNG')]
    return {'assetId':aid,'displayName':'synthetic fixture','downloadFolders':{'default':{'downloadFiletypeCategories':{'zip':{'downloads':rows}}}}}

class TestImporter(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup);self.root=Path(self.temp.name)
        self.target=self.root/'assets/nomade/ambientcg';self.target.mkdir(parents=True)
        self.sel=self.root/'selection.json';self.sel.write_text(json.dumps({'island':'nomade','layers':{x:'Fixture001' for x in acg.SLOTS},'source_resolution':'2K','runtime_size':1024}))
        self.patch=patch.multiple(acg,ROOT=self.target,PROJECT=self.root,SELECTION=self.sel);self.patch.start();self.addCleanup(self.patch.stop)
        self.zip=self.root/'fixture.zip';fixture(self.zip)
    def test_official_nested_schema_selection(self):
        self.assertEqual(acg.choose(asset(),'2K')['attribute'],'2K-PNG')
        self.assertEqual(acg.choose(asset(res='4K'),'4K')['attribute'],'4K-PNG')
        with self.assertRaises(ValueError):acg.choose(asset(),'4K')
    def test_model_selection(self):
        a=asset();a['downloadFolders']['default']['downloadFiletypeCategories']['zip']['downloads']=[{'attribute':'GLTF-2K','downloadLink':'https://ambientcg.com/get?file=Tree_GLTF-2K.zip'}]
        self.assertEqual(acg.choose(a,'2K',True)['attribute'],'GLTF-2K')
    def test_urls(self):
        for bad in ('http://ambientcg.com/a','https://ambientcg.com.evil.test/a','https://user@ambientcg.com/a','https://localhost/a'):
            with self.assertRaises(ValueError):acg.safe_url(bad)
        self.assertTrue(acg.safe_url('https://acg-download.struffelproductions.com/a'))
    def test_zip_traversal_and_windows_names(self):
        for name in ('../evil.png','a/../../evil.png','C:/evil.png','a\\evil.png','CON.png','a//b.png','/evil.png'):
            z=self.root/'bad.zip'
            # zipfile on Windows converts a backslash on write. Keep the original
            # member spelling in both the local header and central directory.
            spelling=name.replace('\\','~')
            with zipfile.ZipFile(z,'w') as f:f.writestr(spelling,b'bad')
            if spelling!=name:z.write_bytes(z.read_bytes().replace(spelling.encode(),name.encode()))
            with self.subTest(name=name),self.assertRaises(ValueError):acg.extract(z,self.root/'bad')
    def test_zip_symlink(self):
        z=self.root/'bad.zip';info=zipfile.ZipInfo('a.png');info.create_system=3;info.external_attr=0o120777<<16
        with zipfile.ZipFile(z,'w') as f:f.writestr(info,'../bad')
        with self.assertRaises(ValueError):acg.extract(z,self.root/'bad')
    def test_zip_duplicate(self):
        z=self.root/'bad.zip'
        with zipfile.ZipFile(z,'w') as f:f.writestr('A.png','a');f.writestr('a.png','b')
        with self.assertRaises(ValueError):acg.extract(z,self.root/'bad')
    def test_maps_and_height(self):
        raw=self.root/'raw';raw.mkdir();acg.extract(self.zip,raw);out=self.root/'prepared';info=acg.pack(raw,out,1024)
        a=Image.open(out/'ah.png');b=Image.open(out/'nra.png');self.assertEqual(a.getpixel((0,0)),(90,120,65,127));v=b.getpixel((0,0));self.assertLess(v[1],128);self.assertEqual(v[2:],(192,160));self.assertIn('NormalGL',info['maps']['normal_gl']);self.assertTrue((out/'albedo_opacity.png').exists());self.assertEqual(Image.open(out/'albedo_opacity.png').getpixel((0,0))[3],128)
    def test_missing_required(self):
        fixture(self.zip,'NormalGL');raw=self.root/'raw';raw.mkdir();acg.extract(self.zip,raw)
        with self.assertRaises(ValueError):acg.pack(raw,self.root/'out',1024)
    def args(self,**kw):
        d=dict(search=None,type='Material',resolution=None,runtime_size=None,model=None,variant=None,disable=False);d.update(kw);return SimpleNamespace(**d)
    def test_pipeline_cache_atomic_disable(self):
        def fake_download(row,dst):shutil.copyfile(self.zip,dst);return acg.sha(dst)
        with patch.object(acg,'api',return_value=[asset()]),patch.object(acg,'download',side_effect=fake_download) as dl:
            acg.run(self.args());pointer=self.target/'active.json';old=pointer.read_bytes();m=json.loads(old);self.assertEqual(len(m['layers']),14);self.assertTrue(m['enabled']);self.assertEqual(dl.call_count,1)
            acg.verify_profile()
            acg.run(self.args());self.assertEqual(dl.call_count,1);self.assertEqual(old,pointer.read_bytes())
            # failed second selection cannot overwrite current profile
            with patch.object(acg,'api',return_value=[]):
                with self.assertRaises(ValueError):acg.run(self.args())
            self.assertEqual(old,pointer.read_bytes());self.assertFalse((self.target/'.import.lock').exists())
            # damage prepared map; cache refuses it, original active file remains unchanged
            rel=m['layers']['grass']['ah'];(self.root/rel).write_bytes(b'bad')
            with self.assertRaises(ValueError):acg.run(self.args())
            self.assertEqual(old,pointer.read_bytes());acg.run(self.args(disable=True));self.assertFalse(json.loads(pointer.read_text())['enabled'])
    def test_source_cache_shared_across_runtime_sizes(self):
        def fake_download(row,dst):shutil.copyfile(self.zip,dst);return acg.sha(dst)
        with patch.object(acg,'download',side_effect=fake_download) as dl:
            a=asset();row=acg.choose(a,'2K');s1,r1=acg.source_cache(a,row,'2K');s2,r2=acg.source_cache(a,row,'2K');self.assertEqual(s1,s2);self.assertEqual(dl.call_count,1)
    def test_lock(self):
        (self.target/'.import.lock').touch()
        with self.assertRaises(ValueError):acg.run(self.args())
if __name__=='__main__': unittest.main(verbosity=2)
