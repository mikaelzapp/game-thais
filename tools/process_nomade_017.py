"""Blender 4.5 headless. Generate four independent meshes per local variant, sharing all PBR maps."""
from pathlib import Path
import json, sys, hashlib, struct
import bpy
import numpy as np
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from nomade_blend import simplify, glb, canopy

CONF=ROOT/'resources/nomade/reborn'
OUT=ROOT/'assets/nomade/reborn'
CACHE=ROOT.parent/'nomade_tools_017/cache'
POLICY=json.loads((CONF/'allowed_assets_017.json').read_text())
BUDGET={'tree':[4600,1600,520,164],'rock':[2600,780,190,52],'plant':[690,250,86,34]}


def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def read_meshes(aid,role):
    folder=CACHE/aid
    model=json.loads((folder/(aid+'_2k.gltf')).read_text())
    data=(folder/(aid+'.bin')).read_bytes()
    def attr(i,n):
        a=model['accessors'][i]
        b=model['bufferViews'][a['bufferView']]
        assert b['buffer']==0 and 'byteStride' not in b and 'sparse' not in a
        return np.frombuffer(data,{5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],
                             count=n*a['count'],offset=b.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    for node in model['nodes']:
        if 'mesh' not in node:continue
        assert 'matrix' not in node and 'rotation' not in node
        scale=node.get('scale',[1.,1.,1.])
        assert len(set(scale))==1
        parts=[]
        for s in model['meshes'][node['mesh']]['primitives']:
            name=model['materials'][s['material']]['name'].removesuffix('_dead')
            coords=attr(s['attributes']['POSITION'],3)
            v=coords[:,[0,2,1]].copy()
            v[:,1]*=-1
            v*=scale[0]
            f=attr(s['indices'],1).reshape(-1,3).astype('i')
            uv=attr(s['attributes']['TEXCOORD_0'],2).copy()
            uv[:,1]=1-uv[:,1]
            assert f.max()<len(v) and np.isfinite(v).all() and np.isfinite(uv).all()
            # Weld coincident positions while keeping UVs per corner.
            if role=='rock':
                v,inv=np.unique(v,axis=0,return_inverse=True)
                parts.append((name,(v,inv[f],uv[f])))
            else:
                parts.append((name,(v,f,uv[f])))
        yield node['name'],parts


def foliage(source,aid,budget,height,lod):
    # Nested samples from the original tree, never the demonstration scene.
    fir=aid=='fir_sapling_medium'
    xyz,faces,uv=canopy(source,'fir_tree_01' if fir else 'pine_tree_01',budget,height,lod)
    q=xyz.reshape(-1,4,3)
    centers=q.mean(1,keepdims=True)
    q[:]=centers+(q-centers)*([1.34,1.42,1.58,1.70][lod] if fir else [1.35,1.55,1.84,2.16][lod])
    if fir:
        corners=np.array([[.292,.17],[.664,.17],[.664,.607],[.292,.607]],'f')
        uv=corners[faces%4]
    xyz[:,2]=np.clip(xyz[:,2],.025*height,height)
    return xyz,faces,uv


def leaf_groups(source,aid,cap):
    # Decimate the supporting stem independently. Approximate distant leaves by
    # their UV-parametrized planes, retaining the projected silhouette of each leaf.
    xyz,faces,uv=source
    labels=np.arange(len(xyz))
    while True:
        previous=labels.copy()
        low=labels[faces].min(axis=1)
        for i in range(3):np.minimum.at(labels,faces[:,i],low)
        labels=labels[labels]
        if np.array_equal(previous,labels):break
    components=labels[faces[:,0]]
    groups=[]
    for item in np.unique(components):
        keep=components==item
        points=xyz[faces[keep]]
        area=np.linalg.norm(np.cross(points[:,1]-points[:,0],points[:,2]-points[:,0]),axis=1).sum()
        groups.append((float(area),np.ptp(points[:,:,2]),(xyz,faces[keep],uv[keep])))
    groups.sort(key=lambda item:-item[0])
    parts=[]
    if aid=='shrub_03':
        stem=max(groups,key=lambda item:item[1])
        groups=[g for g in groups if g is not stem]
        parts.append(simplify(stem[2],min(cap//2,36)))
    available=cap-sum(len(q[1]) for q in parts)
    for area,_,(v,f,u) in groups[:available//2]:
        if area<groups[0][0]*.017:continue
        coord=u.reshape(-1,2)
        p=v[f].reshape(-1,3)
        # Span the material's oriented UV rectangle, with no foreign atlas cells.
        center=coord.mean(0)
        axes=np.linalg.eigh(np.cov((coord-center).T))[1]
        st=(coord-center)@axes
        x,y=st.min(0)
        a,b=st.max(0)
        rect=np.array([[x,y],[a,y],[a,b],[x,b]])@axes.T+center
        transform=np.linalg.lstsq(np.c_[coord,np.ones(len(coord))],p,rcond=None)[0]
        q=np.c_[rect,np.ones(4)]@transform
        q=np.clip(q,p.min(0),p.max(0))
        idx=np.array([[0,1,2],[0,2,3]])
        parts.append((q,idx,rect[idx]))
    vs=[];fs=[];us=[];offset=0
    for v,f,u in parts:
        ids,idx=np.unique(f.ravel(),return_inverse=True)
        vs.append(v[ids]);fs.append(idx.reshape(-1,3)+offset);us.append(u);offset+=len(ids)
    return np.concatenate(vs),np.concatenate(fs),np.concatenate(us)


def export(path,parts):
    count=glb(path,parts)
    raw=path.read_bytes()
    n=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+n])
    doc['asset']['generator']='Thais 01.7 / Blender'
    # Share the actual fine-needle alpha atlas with the mature pine.
    for im in doc['images']:
        if im['uri'].startswith('pine_sapling_small_twig_'):
            im['uri']='../../processed/models/pine_tree_01/'+im['uri'].replace('pine_sapling_small','pine_tree_01')
    for mat in doc['materials']:
        mat['occlusionTexture']=mat['pbrMetallicRoughness']['metallicRoughnessTexture']
    meta=json.dumps(doc,separators=(',',':')).encode()
    meta+=b' '*(-len(meta)%4)
    path.write_bytes(struct.pack('<4sIIII',b'glTF',2,len(raw)+len(meta)-n,len(meta),0x4e4f534a)+meta+raw[20+n:])
    return count


def variant(aid,role,index,name,parts):
    v=parts[0][1][0]
    low=min(p[0][:,2].min() for _,p in parts)
    height=max(p[0][:,2].max() for _,p in parts)-low
    if role=='rock':
        origin=(v.min(0)+v.max(0))*.5
    else:
        origin=np.median(v[v[:,2]<v[:,2].min()+.03*height],axis=0)
    origin[2]=low
    for _,(xyz,_,_) in parts:xyz-=origin
    levels=[]
    for lod,cap in enumerate(BUDGET[role]):
        items=[]
        if role=='tree':
            wood=parts[0][1]
            if len(parts)>2:
                a,b,c=wood
                d,e,f=parts[2][1]
                wood=(np.concatenate([a,d]),np.concatenate([b,e+len(a)]),np.concatenate([c,f]))
            trunk=simplify(wood,int(cap*.27))
            items.append((parts[0][0],False,trunk))
            items.append((parts[1][0],True,foliage(parts[1][1],aid,cap-len(trunk[1]),height,lod)))
        else:
            if role=='plant' and lod>=2:
                if aid=='weed_plant_02' and lod==2:
                    cap=130
                    part=simplify(parts[0][1],cap)
                else:part=leaf_groups(parts[0][1],aid,cap)
            else:part=simplify(parts[0][1],cap)
            items.append((parts[0][0],role=='plant',part))
        # Uniform scale preserves proportions. Reset only the origin lost during decimation.
        points=np.concatenate([v[np.unique(f)] for _,_,(v,f,u) in items])
        floor=points[:,2].min()
        factor=height/np.ptp(points[:,2])
        assert .65<factor<1.6,(name,lod,factor)
        adjusted=[(mat,masked,((v-[0,0,floor])*factor,f,u)) for mat,masked,(v,f,u) in items]
        dims=np.ptp(points,axis=0)[[0,2,1]]*factor
        file=OUT/aid/f'v{index}_lod{lod}.glb'
        total=export(file,adjusted)
        assert 0<total<=cap and (not levels or total<levels[-1]['triangles']),(name,lod,total)
        levels.append(dict(file=file.name,triangles=total,dimensions=dims.tolist(),sha256=digest(file)))
    print('PASS',name,[s['triangles'] for s in levels],np.round(levels[0]['dimensions'],3),flush=True)
    return dict(name=name,height_m=float(height),lods=levels)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    entries={}
    for aid,role in POLICY['additional'].items():
        receipt=OUT/aid/'receipt.json'
        maps=json.loads((CACHE/aid/'maps.json').read_text())
        assert all(digest(OUT/aid/k)==m['sha256'] for k,m in maps.items())
        if receipt.exists() and json.loads(receipt.read_text()).get('recipe',1)==(2 if role in ('tree','plant') else 1):
            e=json.loads(receipt.read_text())
            assert maps==e['maps'] and all(digest(OUT/aid/l['file'])==l['sha256'] for v in e['variants'] for l in v['lods'])
        else:
            models=[]
            if role!='surface':
                for i,(name,parts) in enumerate(read_meshes(aid,role)):
                    models.append(variant(aid,role,i,name,parts))
            e=dict(role=role,maps=maps,variants=models)
            if role in ('tree','plant'):e['recipe']=2
            receipt.write_text(json.dumps(e,indent=2)+'\n')
        entries[aid]=e
    save=dict(version='01.7',island='nomade',allowlist_sha256=digest(CONF/'allowed_assets_017.json'),
              assets=entries,inherited=POLICY['inherited'])
    (CONF/'manifest_017.json').write_text(json.dumps(save,indent=2)+'\n',newline='\r\n')
    scene=CONF/'landscape_017.json'
    if scene.exists():
        doc=json.loads(scene.read_text())
        doc['sha256']['resources/nomade/reborn/manifest_017.json']=digest(CONF/'manifest_017.json')
        scene.write_text(json.dumps(doc,separators=(',',':'))+'\n',newline='\r\n')
    print('PASS library',len(entries),sum(len(e['variants']) for e in entries.values()),flush=True)


if __name__=='__main__':main()
