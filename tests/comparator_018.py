"""Optional offline browser smoke test for the local HTML comparator."""
import sys,tempfile,subprocess
from pathlib import Path

docs=Path(__file__).resolve().parents[1]/'docs'
s=(docs/'NOMADE_COMPARAR_01_8.html').read_text(encoding='utf8')
s=s.replace('<meta charset="utf-8">','<meta charset="utf-8"><base href="'+docs.as_uri()+'/">')
s=s.replace('</html>',"""<script>
const assert=ok=>{if(!ok)throw Error("check failed")};
assert(el('rail').childElementCount===17);
const visited=new Set();
for(let i=0;i<17;i++){
 el('next').click();
 visited.add(el('current').src);
 assert(el('prior').src.endsWith('before/'+views[index][1]+'.png'));
 assert(el('current').src.endsWith('after/'+views[index][1]+'.png'));
}
assert(visited.size===17);
el('split').value=74;
el('split').dispatchEvent(new Event('input'));
assert(el('photo').style.getPropertyValue('--split')==='74%');
el('gallery').click();
assert(el('prior').hidden && el('rail').childElementCount===27);
el('prev').click();
assert(el('current').src.endsWith('lighting/21.png'));
el('compare').click();
assert(!el('prior').hidden);
document.body.setAttribute('data-test','passed-018');
</script></html>""")
with tempfile.TemporaryDirectory(prefix='thais018-') as tmp:
    p=Path(tmp)/'check.html'
    p.write_text(s,encoding='utf8')
    cmd=[sys.argv[1],'--headless','--disable-gpu','--disable-background-networking','--disable-sync',
         '--no-first-run','--disable-extensions','--no-default-browser-check','--user-data-dir='+str(Path(tmp)/'profile'),
         '--dump-dom',p.as_uri()]
    result=subprocess.run(cmd,capture_output=True,timeout=40,check=True)
    assert b'data-test="passed-018"' in result.stdout,result.stderr[-400:]
print('PASS Chromium 17 pairs, slider, 27 gallery items, previous/next and return to comparison')
