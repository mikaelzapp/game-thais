"""Select individual plants and source LODs. Stage Blender inputs outside the project."""
from import_forest_017a import *
from scipy.spatial import cKDTree
INPUT=CACHE/'inputs'
RED=CACHE/'simplified'
for d in [INPUT,RED,OUT/'maps']:d.mkdir(exist_ok=True,parents=True)
def definitions(key):
    if key=='oak':
        for i,j in enumerate([3,15,27,39,53,65,77,89,103,115,127,139,151,163,191,203,215]):
            yield f'oak_{i+1:02}',[[j+3],[j+6],[j+9]],'carvalho'
    elif key=='fir':
        for i in range(9):yield f'fir_{i+1}',[[7+12*i-3],[7+12*i],[10+12*i]],'abeto'
    elif key=='birch':
        for i in range(5):
            j=3+10*i
            yield 'birch_'+str(i+1),[[10],[4],[7]] if not i else [[j+4],[j+7],[j+1]],'bétula'
    elif key=='mighty':
        for i,j in enumerate([3,10,15]):yield 'mighty_'+str(i+1),[[j,j+2]],'carvalho'
    elif key=='mixed':
        for n,tag in {3:'macieira',6:'freixo',9:'cerejeira',12:'ameixeira',15:'azevinho',18:'framboeseira',33:'tronco de conífera',35:'conífera seca',37:'conífera seca',39:'conífera jovem',42:'arbusto',45:'abeto',48:'abeto nobre',51:'pinheiro',54:'bétula',57:'bétula',60:'bétula dourada',63:'bétula dourada',66:'bordo',69:'carvalho',72:'bétula',75:'arbusto',78:'árvore seca',80:'árvore seca',83:'tronco caído',85:'arbusto',88:'muda decídua',91:'muda decídua'}.items():
            yield f'grove_{n}',[[n]],tag
    else:yield key,[[0]],dict(big='árvore retorcida',ancient='ancestral',oakscan='carvalho escavado',cave='árvore de raízes',island_tree_01='árvore costeira',island_tree_03='árvore costeira',tree_small_02='árvore jovem')[key]

def convert(s,m,materials):
    name=s.key+'_'+str(m)
    if name in materials:return name
    mat=s.d['materials'][m]
    leaf=mat.get('alphaMode','OPAQUE')!='OPAQUE'
    pbr=mat.get('pbrMetallicRoughness',{})
    size=2048 if s.key in ('oak','fir','ancient','oakscan','big','cave','birch') else 1024
    if s.key=='mixed':size=1024 if leaf or m in [0,4,8,14,21,24,28] else 512
    if s.key in PH:
        base=s.d['images'][s.d['textures'][pbr['baseColorTexture']['index']]['source']]['uri'].split('_diff_')[0]
        def read(kind):
            for ext in ('png','jpg'):
                path=base+'_'+kind+'_2k.'+ext
                if path in s.z.namelist():return Image.open(io.BytesIO(s.z.read(path)))
        c=read('diff').convert('RGBA')
        alpha=read('alpha')
        if alpha:
            if len(alpha.getbands())>1:alpha=alpha.getchannel(0)
            if alpha.mode.startswith('I'):alpha=Image.fromarray((np.asarray(alpha)/257).astype('u1'))
            c.putalpha(alpha)
        norm=read('nor_gl')
    else:
        i=pbr.get('baseColorTexture',{}).get('index')
        if i is None:i=mat['extensions']['KHR_materials_pbrSpecularGlossiness']['diffuseTexture']['index']
        c=s.image(i)
        norm=s.image(mat['normalTexture']['index']) if 'normalTexture' in mat else None
    if leaf:
        c=c.convert('RGBA')
        assert c.getextrema()[3][0]<100,(name,c.mode)
    maps={}
    for kind,image in [('color',c),('normal',norm if not leaf else None)]:
        if image is None:continue
        image.thumbnail((size,size),Image.Resampling.LANCZOS)
        if not leaf:image=image.convert('RGB')
        data=io.BytesIO()
        image.save(data,format='PNG',compress_level=2)
        b=data.getvalue()
        h=hashlib.sha256(b).hexdigest()
        file='maps/'+h[:18]+'_'+('leaf' if leaf else kind)+'.png'
        p=OUT/file
        if not p.exists():p.write_bytes(b)
        assert digest(p)==h
        maps[kind]=file
    materials[name]=dict(leaf=leaf,**maps)
    return name

def compact(v,f,u):
    # Merge scan partitions without joining disjoint UV charts.
    return v.astype('f'),f.astype('i'),u.astype('f')

def stage(key):
    s=Source(key)
    materials={}
    rows=[]
    for name,groups,tag in definitions(key):
        row=dict(name=name,origin=key,tag=tag,groups=groups,levels=[])
        for l,nodes in enumerate(groups):
            bymat={}
            for node in nodes:
                for m,v,f,uv in s.parts(node):
                    a=bymat.setdefault(m,[[],[],[],0])
                    a[0].append(v)
                    a[1].append(f+a[3])
                    a[2].append(uv)
                    a[3]+=len(v)
            level=[]
            for m,(vs,fs,us,_) in bymat.items():
                mat=convert(s,m,materials)
                v,f,u=compact(np.concatenate(vs),np.concatenate(fs),np.concatenate(us))
                assert np.isfinite(v).all() and np.isfinite(u).all()
                leaf=materials[mat]['leaf']
                path=f'{name}_{l}_{m}'
                if key in ('cave','oakscan'):
                    # Stitch boundaries before simplification. Store face corner UVs independently.
                    idx=np.round(v,5)
                    _,first,inv=np.unique(idx,axis=0,return_inverse=True,return_index=True)
                    corners=u[f]
                    v=v[first]
                    f=inv.reshape(-1)[f]
                    keep=(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,2]!=f[:,0])
                    f=f[keep];corners=corners[keep]
                    if key=='cave':
                        # Remove the scanned sloped ground sheet around the twin bole.
                        centers=v[f].mean(1)
                        keep=(centers[:,1]>1.42)&(np.hypot(centers[:,0]+.68,centers[:,2]+5.6)<2.56)
                        f=f[keep];corners=corners[keep]
                elif key in PH and leaf:
                    # The leaf meshes contain up to two million faces. Sample leaf clusters by position.
                    centers=v[f[::39]].mean(1)
                    ix=np.unique(np.floor(centers/.16),axis=0,return_index=True)[1]
                    np.save(INPUT/(name+'_clusters.npy'),centers[ix])
                    continue
                else:corners=u[f]
                budgets=[]
                if not leaf and len(groups)==1:
                    cap=48000 if key in ('cave','oakscan') else (26000 if key in ('ancient','mighty','big') else (7500 if key in PH else 5800))
                    budgets=[cap,cap//3,cap//9] if cap>=20000 else [cap,1550,470]
                if key in PH and len(f)>180000:
                    # Keep larger branch components, fine shoots are represented by the foliage clusters.
                    from scipy.sparse.csgraph import connected_components
                    from scipy.sparse import coo_matrix
                    parts=connected_components(coo_matrix((np.ones(len(f)*2),(f[:,[0,1]].ravel(),f[:,[1,2]].ravel())),shape=(len(v),len(v))),directed=False)[1]
                    keep=np.bincount(parts)[parts[f[:,0]]]>60
                    if keep.sum()>500: f=f[keep];corners=corners[keep]
                np.savez(INPUT/(path+'.npz'),v=v,f=f,u=corners)
                level.append(dict(part=path,material=mat,budget=budgets,triangles=len(f)))
            row['levels'].append(level)
        rows.append(row)
    save(INPUT/(key+'.json'),dict(rows=rows,materials=materials))
    print('PASS stage',key,len(rows),flush=True)
if __name__=='__main__':
    import sys
    for k in sys.argv[1:] or ['oakscan','cave','ancient','big','mighty','mixed','oak','fir','birch',*PH]:
        stage(k)
