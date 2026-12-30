const fs=require('node:fs'), assert=require('node:assert/strict'), vm=require('node:vm')
const html=fs.readFileSync('docs/NOMADE_COMPARAR_01_7.html','utf-8')
const elements={}
for(const [,id] of html.matchAll(/id="(.*?)"/g))elements[id]={}
const input={}
const e=elements
e.strip.children=[]
e.strip.appendChild=x=>e.strip.children.push(x)
e.view.add=()=>{}
e.screen.style={setProperty:(k,v)=>e.screen[k]=v}
const document={getElementById:id=>e[id],querySelector:()=>input,createElement:()=>({setAttribute(k,v){this[k]=v},append(){}})}
vm.runInNewContext(html.split('<script>')[1].split('</script>')[0],{document,Option:class{},Image:class{}})
assert.equal(e.view.selectedIndex,12)
assert.equal(e.strip.children.length,14)
let pngs=new Set()
for(let i=0;i<14;i++){
 e.strip.children[i].onclick()
 assert.equal(e.view.selectedIndex,i)
 assert.equal(e.strip.children[i]['aria-pressed'],'true')
 const suffix=String(i).padStart(2,'0')+'.png'
 assert.equal(e.before.src,'screenshots/01_7/before/'+suffix)
 assert.equal(e.after.src,'screenshots/01_7/reborn/'+suffix)
 for(const link of [e.source.href,e.official.href]){
  assert(fs.existsSync('docs/'+link))
  pngs.add(link)
 }
}
assert.equal(pngs.size,28)
e.next.onclick()
assert.equal(e.view.selectedIndex,0)
e.prev.onclick()
assert.equal(e.view.selectedIndex,13)
input.oninput({target:{value:72}})
assert.equal(e.screen['--pos'],'72%')
e.reset.onclick()
assert.equal(input.value,50)
assert.equal(e.screen['--pos'],'50%')
const gallery=[...html.matchAll(/<img src="(.*?)"/g)]
assert.equal(gallery.length,32)
for(const [,link] of gallery){
 assert(fs.existsSync('docs/'+link))
 pngs.add(link)
}
assert.equal(pngs.size,60)
console.log('PASS Node VM, simulated DOM. 14 pairs, 32 gallery PNG paths, previous/next wrap, slider input and reset.')
