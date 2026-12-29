"""Headless Blender 4.5. Select one plant, never the layout, scatter surface or alternate LODs."""
import bpy
import numpy as np
import json
import struct
import zlib
from pathlib import Path

# Object suffix, reference height (m). The source tree LOD2 already has the complete canopy.
SPEC = {
    'pine_tree_01': ('_a_LOD2', 8.), 'fir_tree_01': ('_a_LOD2', 7.5),
    'pine_sapling_medium': ('_a_LOD2', 2.4), 'grass_bermuda_01': ('_medium_c', .04),
    'grass_medium_01': ('_mid_a_LOD2', .18), 'grass_medium_02': ('_c', .26),
    'moss_01': ('_a_LOD0', .07), 'dandelion_01': ('_a_LOD2', .18),
    'flower_heliophila': ('_small_LOD3', .24), 'flower_empodium': ('_a_LOD0', .15),
    'fern_02': ('_b', .42), 'shrub_01': ('_a_LOD2', .7),
    'pine_roots': ('_b', .15), 'tree_stump_01': ('', .5),
}

def png(path, data):
    # Raw data channels, no Blender display transform or premultiplication.
    u8 = np.rint(data[::-1].clip(0, 1)*255).astype('u1')
    h,w,c = u8.shape
    def chunk(tag, b):
        return struct.pack('>I',len(b))+tag+b+struct.pack('>I',zlib.crc32(tag+b))
    scan = b''.join(b'\0'+row.tobytes() for row in u8)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6 if c==4 else 2,0,0,0))
                     +chunk(b'IDAT', zlib.compress(scan,4))+chunk(b'IEND',b''))

def pack_maps(folder, stage, name, masked):
    def pixels(suffix):
        files = list((folder/'textures').glob(name+'_'+suffix+'_*k.*'))
        if len(files)!=1:
            raise ValueError((name,suffix,files))
        im = bpy.data.images.load(str(files[0]),check_existing=False)
        im.colorspace_settings.name = 'Non-Color'
        if max(im.size)>1024:
            im.scale(1024,1024)
        buf = np.empty(im.size[0]*im.size[1]*4,'f')
        im.pixels.foreach_get(buf)
        data = buf.reshape(im.size[1],im.size[0],4)
        bpy.data.images.remove(im)
        return data
    color = pixels('diff')
    color[:,:,3] = pixels('alpha')[:,:,0] if masked else 1
    normal = pixels('nor_gl')[:,:,:3]
    orm = np.zeros_like(normal)
    orm[:,:,0] = 1
    orm[:,:,1] = pixels('rough')[:,:,0]
    if masked and (color[:,:,3].min()>.2 or color[:,:,3].max()<.8):
        raise ValueError('Missing alpha range '+name)
    for suffix,im in [('color',color),('normal',normal),('orm',orm)]:
        png(stage/(name+'_'+suffix+'.png'),im)

def read_mesh(obj):
    m=obj.data
    m.calc_loop_triangles()
    count=len(m.loop_triangles)
    def array(items,prop,n,dtype='f'):
        data=np.empty(n*len(items),dtype)
        items.foreach_get(prop,data)
        return data.reshape(-1,n)
    v=array(m.vertices,'co',3)
    uv=m.attributes.get('UVMap')
    if uv is None or uv.domain!='CORNER':
        uv=next(x for x in m.attributes if x.data_type=='FLOAT2' and x.domain=='CORNER')
    coords=array(uv.data,'vector',2 if uv.data_type=='FLOAT2' else 3)[:,:2]
    faces=array(m.loop_triangles,'vertices',3,'i')
    loops=array(m.loop_triangles,'loops',3,'i')
    slots=array(m.loop_triangles,'material_index',1,'i').reshape(count)
    return v,faces,coords[loops],slots

def largest_components(v, faces, uv, limit):
    # A collapse cannot eliminate disconnected twigs. Retain whole branches by area.
    labels=np.arange(len(v))
    while True:
        parent=labels.copy()
        low=labels[faces].min(axis=1)
        for i in range(3):
            np.minimum.at(labels,faces[:,i],low)
        labels=labels[labels]
        if np.array_equal(parent,labels):break
    ids=labels[faces[:,0]]
    p=v[faces]
    areas=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1)
    scores=np.bincount(ids,weights=areas)
    keep=np.isin(ids,np.argsort(-scores)[:limit])
    return v,faces[keep],uv[keep]

def simplify(part, budget, retry=False):
    """Collapse only connected geometry. Preserve UV seams and discard loose/degenerate faces."""
    v,faces,uv=part
    if len(faces)<=budget:
        return part
    if retry or len(faces)>budget*4:
        v,faces,uv=largest_components(v,faces,uv,1 if retry else max(1,budget//10))
        if len(faces)<=budget:return v,faces,uv
    ids,idx=np.unique(faces.flatten(),return_inverse=True)
    m=bpy.data.meshes.new('component')
    m.from_pydata(v[ids].tolist(),[],idx.reshape(-1,3).tolist())
    m.uv_layers.new(name='UVMap').data.foreach_set('uv',np.ascontiguousarray(uv,dtype='f').ravel())
    m.update()
    obj=bpy.data.objects.new('component',m)
    bpy.context.scene.collection.objects.link(obj)
    mod=obj.modifiers.new('simplify','DECIMATE')
    mod.use_collapse_triangulate=True
    mod.ratio=budget/len(faces)
    result=None
    for _ in range(4):
        deps=bpy.context.evaluated_depsgraph_get()
        ev=obj.evaluated_get(deps)
        q,f,u,_=read_mesh(ev)
        if len(f)>0:
            result=(q,f,u)
        if 0<len(f)<=budget:break
        mod.ratio*=.97*budget/max(len(f),1)
    bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.meshes.remove(m)
    if (result is None or len(result[1])>budget) and not retry:
        return simplify(part,budget,True)
    if result is None:raise ValueError('Decimation failed')
    if len(result[1])>budget:
        # Open scan boundaries can stall collapse. Drop the smallest residual slivers.
        q,f,u=result
        p=q[f]
        area=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1)
        keep=np.argsort(-area)[:budget]
        return q,f[keep],u[keep]
    return result

def clump(parts, n, height, width):
    # Distribute source tufts radially around the anchor, never include the demo ground plane.
    vs=[];fs=[];uv=[];offset=0
    for i in range(n):
        v,f,u=parts[i%len(parts)]
        a=2.39996323*i
        rot=np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]])
        q=(v-v.min(0))*height/np.ptp(v[:,2])
        q[:,:2]-=q[:,:2].max(0)/2
        q[:,:2]*=1.75 if height<.05 else 1
        q[:,0]+=.30*width*np.sqrt(i/max(n-1,1))
        vs.append(q@rot);fs.append(f+offset);uv.append(u);offset+=len(v)
    v=np.concatenate(vs)
    v[:,:2]*=width/max(np.ptp(v[:,:2],axis=0))
    return v,np.concatenate(fs),np.concatenate(uv)

def canopy(part, aid, budget, height, lod):
    # Derive a nested set of real twig positions weighted by surface area.
    # Each retained cluster uses the source atlas, with wider coverage at distance.
    v,f,_=part
    p=v[f]
    area=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1)
    rng=np.random.default_rng(12001)
    n=min(budget//2,np.count_nonzero(area))
    order=np.argsort(-np.log(rng.uniform(.000001,1,len(area)))/np.maximum(area,1e-14))[:n]
    center=p[order].mean(1)
    fir=aid=='fir_tree_01'
    angle=np.arctan2(center[:,1],center[:,0])+rng.uniform(-.8,.8,n)
    slope=rng.uniform(-.65,.75,n)+(0.45 if fir else .12)
    axis=np.stack([np.cos(angle),np.sin(angle),slope],1)
    axis/=np.linalg.norm(axis,axis=1)[:,None]
    side=np.stack([-np.sin(angle),np.cos(angle),np.zeros(n)],1)
    turn=rng.uniform(-1.35,1.35,n)[:,None]
    side=side*np.cos(turn)+np.cross(side,axis)*np.sin(turn)
    size=(height*np.array([.042,.060,.086,.125])[lod]*rng.uniform(.69,1.35,n))[:,None]
    if aid=='pine_sapling_medium':size*=1.22
    side*=size*(.50 if fir else .31)
    axis*=size*.54
    verts=np.stack([center-side-axis,center+side-axis,center+side+axis,center-side+axis],1)
    verts[:,:,2]=np.clip(verts[:,:,2],.035*height,height)
    # Atlas rectangles in bottom-left Blender UV space.
    u0,v0,u1,v1=(.292,.18,.655,.60) if fir else (.022,.54,.30,.99)
    uv=np.array([[u0,v0],[u1,v0],[u1,v1],[u0,v1]],'f')
    idx=np.array([[0,1,2],[0,2,3]])
    return verts.reshape(-1,3),(idx[None,:,:]+np.arange(n)[:,None,None]*4).reshape(-1,3),np.tile(uv[idx],(n,1,1))

def glb(path,parts):
    """glTF 2.0 binary geometry, shared texture URIs for all four LODs of an asset."""
    buf=bytearray()
    doc=dict(asset={'version':'2.0','generator':'Thais 01.6.1 / Blender'},scene=0,scenes=[{'nodes':[0]}],
             nodes=[{'mesh':0,'name':'Plant'}],meshes=[{'primitives':[]}],bufferViews=[],accessors=[],images=[],textures=[],materials=[])
    def accessor(a,kind):
        data=np.ascontiguousarray(a,dtype='<u4' if kind=='SCALAR' else '<f4')
        if not np.isfinite(data).all():raise ValueError('Nonfinite vertex data')
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=data.nbytes))
        buf.extend(data.tobytes())
        row=dict(bufferView=len(doc['bufferViews'])-1,componentType=5125 if kind=='SCALAR' else 5126,count=len(data),type=kind)
        if kind=='VEC3':row.update(min=data.min(0).tolist(),max=data.max(0).tolist())
        doc['accessors'].append(row)
        return len(doc['accessors'])-1
    total=0
    for name,masked,(v,f,uv) in parts:
        p=v[f]
        normal=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
        keep=np.linalg.norm(normal,axis=1)>1e-11
        f=f[keep];uv=uv[keep]
        if not len(f):raise ValueError('Empty '+name)
        total+=len(f)
        normals=np.zeros_like(v)
        for i in range(3):np.add.at(normals,f[:,i],normal[keep])
        length=np.linalg.norm(normals,axis=1)
        normals[length<1e-12]=[0,0,1]
        normals/=np.linalg.norm(normals,axis=1)[:,None]
        # Split only at UV seams. Z-up to Y-up is a proper rotation.
        uv=uv.reshape(-1,2).copy()
        uv[:,1]=1-uv[:,1]
        unique,indices=np.unique(np.column_stack([f.ravel(),uv]),axis=0,return_inverse=True)
        ids=unique[:,0].astype(int)
        def y_up(a):return a[ids][:,[0,2,1]]*[1,1,-1]
        attr=dict(POSITION=accessor(y_up(v),'VEC3'),NORMAL=accessor(y_up(normals),'VEC3'),TEXCOORD_0=accessor(unique[:,1:],'VEC2'))
        def tex(suffix):
            i=len(doc['images'])
            doc['images'].append({'uri':name+'_'+suffix+'.png'})
            doc['textures'].append({'source':i})
            return {'index':i}
        pbr=dict(baseColorTexture=tex('color'),metallicRoughnessTexture=tex('orm'),metallicFactor=0.)
        material=dict(name=name,pbrMetallicRoughness=pbr,normalTexture=tex('normal'),doubleSided=masked)
        if masked:material.update(alphaMode='MASK',alphaCutoff=.31)
        doc['materials'].append(material)
        doc['meshes'][0]['primitives'].append(dict(attributes=attr,indices=accessor(indices.ravel(),'SCALAR'),material=len(doc['materials'])-1))
    doc['buffers']=[{'byteLength':len(buf)}]
    meta=json.dumps(doc,separators=(',',':')).encode()
    meta+=b' '*(-len(meta)%4)
    path.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(meta)+len(buf),len(meta),0x4e4f534a)+meta+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
    return total

def prepare(source,entry,stage):
    aid=entry['id'];suffix,target=SPEC[aid]
    is_tree=entry['category']=='tree'
    bermuda=aid=='grass_bermuda_01'
    if source.suffix.lower()!='.blend':raise ValueError('Expected the official Blend package')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    names=[aid+suffix]
    if bermuda:names=[aid+'_medium_'+s for s in 'cbaed']
    if aid=='moss_01':names=[aid+'_'+s+'_LOD0' for s in 'abcde']
    with bpy.data.libraries.load(str(source),link=False) as (src,dst):
        if not set(names)<=set(src.objects):raise ValueError('Source variant missing '+str(names))
        dst.objects=names.copy()
    raw=[read_mesh(obj) for obj in dst.objects]
    v,f,u,slots=raw[0]
    v[:,2]-=v[:,2].min()
    v*=target/v[:,2].max()
    if is_tree:
        # Preserve the trunk base as the pivot, not the centre of the asymmetric crown.
        v[:,:2]-=np.median(v[v[:,2]<target*.012,:2],axis=0)
        materials=[s.material.name if s.material else '' for s in dst.objects[0].material_slots]
        def part(s):
            k=materials.index(aid+s)
            return v,f[slots==k],u[slots==k]
        foliage=part('_twig')
        wood=part('_bark')
        trunk=part('_trunk_a') if aid+'_trunk_a' in materials else None
        maps=[(aid+'_bark',False),(aid+'_twig',True)]
        if trunk:maps.append((aid+'_trunk_a',False))
    else:
        maps=[(aid+('_b' if aid=='pine_roots' else ''),entry['category']!='detail')]
    for name,masked in maps:pack_maps(source.parent,stage,name,masked)
    budgets=[12000,4000,1200,400] if is_tree else ([96,48,24,12] if bermuda else [450,160,60,30])
    result=[]
    for lod,budget in enumerate(budgets):
        if is_tree:
            wood_budget=int(.28*budget)
            bark=simplify(wood,wood_budget//2 if trunk else wood_budget)
            pieces=[bark]
            if trunk:pieces.append(simplify(trunk,wood_budget//2))
            left=budget-sum(len(part[1]) for part in pieces)
            pieces.insert(1,canopy(foliage,aid,left,target,lod))
        else:
            part=(v,f,u)
            if bermuda or aid=='moss_01':
                part=clump([q[:3] for q in raw],([5,3,2,1] if bermuda else [12,7,3,2])[lod],target,.23 if bermuda else .18)
            pieces=[simplify(part,budget)]
        # Keep pivots and scale consistent even when edge collapse removes extremities.
        lo=min(p[0][p[1],2].min() for p in pieces)
        hi=max(p[0][p[1],2].max() for p in pieces)
        adjusted=[]
        for (name,masked),(xyz,faces,uv) in zip(maps,pieces):
            coords=xyz.copy()
            coords[:,2]=(coords[:,2]-lo)*target/(hi-lo)
            adjusted.append((name,masked,(coords,faces,uv)))
        path=stage/f'lod{lod}.glb'
        total=glb(path,adjusted)
        if not 0<total<=budget:raise ValueError(('Triangle budget',lod,total,budget))
        result.append(dict(lod=lod,triangles=total,materials=len(maps),height_m=target,file=path.name,source_objects=names))
    return result
