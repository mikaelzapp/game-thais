"""Grow connected, terrain-bound root ribbons with a solid cross section per stem."""
from import_forest_017a import *
from nomade_ground import terrain,shore,reserved,xx,zz,yy
from scipy.spatial import cKDTree
from scipy.spatial import ConvexHull
import math,zlib,gzip
rng=np.random.default_rng(12001705)
rocks=load(OUT.parent/'reborn/objects.json')[1271:3114]
stems=load(CACHE/'stems.json')
boulders=cKDTree([r[2:5:2] for r in rocks])
planes={}
def hull(row):
    aid,i,x,y,z,yaw,scale,h=row
    if (aid,i) not in planes:
        p=OUT.parent/'reborn'/aid/f'v{i}_lod0.glb'
        d,start=glb(p)
        a=d['accessors'][0]
        assert a['type']=='VEC3'
        buf=d['bufferViews'][a['bufferView']]
        v=np.frombuffer(p.read_bytes(),'<f4',a['count']*3,start+buf.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
        planes[aid,i]=ConvexHull(v).equations
    return planes[aid,i]
def rock_support(p,ground,indices):
    # Vertical intersection of the source rock hull, transformed like Reborn's stone.
    result=ground.copy()
    for i in indices:
        row=rocks[i]
        aid,var,x,y,z,yaw,scale,h=row
        dist=np.linalg.norm(p-[x,z],axis=1)
        if dist.min()>h*1.75:continue
        eq=hull(row)
        a=eq[:,1]
        coords=(p-[x,z])@np.array([[math.cos(yaw),math.sin(yaw)],[-math.sin(yaw),math.cos(yaw)]])/scale
        bound=-(eq[:,3]+coords@eq[:,[0,2]].T)/np.where(abs(a)<1e-9,1e-9,a)
        top=bound[:,a>0].min(1)
        bottom=bound[:,a<0].max(1)
        ok=top>bottom
        result[ok]=np.maximum(result[ok],y-h*.23+top[ok]*scale)
    return result

regions=collections.defaultdict(lambda:dict(wood=[],leaves=[],colliders=[]))
paths=[]
segments=0
over=0
leaf_count=0
def tube(region,points,radii,sides,twist):
    tangent=np.gradient(points,axis=0)
    tangent/=np.maximum(np.linalg.norm(tangent,axis=1)[:,None],1e-8)
    across=np.cross(tangent,[0,1,0])
    across/=np.maximum(np.linalg.norm(across,axis=1)[:,None],1e-8)
    up=np.cross(across,tangent)
    t=np.linspace(0,1,len(points))
    angle=np.linspace(0,2*np.pi,sides+1)[None,:]+twist*t[:,None]
    r=radii[:,None]*(1+.094*np.sin(3*angle+4*t[:,None]))
    norm=across[:,None,:]*np.cos(angle)[:,:,None]+up[:,None,:]*np.sin(angle)[:,:,None]
    v=points[:,None,:]+norm*r[:,:,None]
    length=np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
    tex=np.stack(np.broadcast_arrays(angle/(2*np.pi)*max(1,radii.max()*2.5),length[:,None]/1.8),axis=-1)
    i=np.arange((len(points)-1)*(sides+1)).reshape(-1,sides+1)[:,:-1].ravel()
    idx=(i[:,None]+[0,sides+1,1,1,sides+1,sides+2]).ravel()
    region['wood'].append(tuple(a.reshape(-1,a.shape[-1])[idx].astype('f') for a in (v,norm,tex)))

def leaves(region,x,z,count):
    global leaf_count
    angle=rng.uniform(0,np.pi*2,count)
    size=rng.uniform(.045,.115,count)
    center=np.array([x,z])+rng.normal(0,1.02,(count,2))
    u=np.stack([np.cos(angle),np.sin(angle)],1)*size[:,None]
    b=np.stack([-u[:,1],u[:,0]],1)*.55
    p=np.stack([center-u,center-.29*u+b,center+u,center-.29*u-b],axis=1)
    h=terrain(p[:,:,0],p[:,:,1])[0]+[.014,.026,.019,.018]
    v=np.stack([p[:,:,0],h,p[:,:,1]],-1)
    ids=[0,1,2,0,2,3]
    vertices=v[:,ids].reshape(-1,3)
    uv=np.tile(np.array([[0,.5],[.4,1],[1,.5],[.4,0]])[ids],(count,1))
    region['leaves'].append((vertices,np.tile([0.,1.,0.],(len(vertices),1)),uv))
    leaf_count+=count

for x,z,h,d,uid,model in stems:
    region=regions[(int(x//32),int(z//32))]
    hero=h>=39.
    heavy=h>=25.
    count=int(rng.integers(10,14) if hero else rng.integers(6,9) if heavy else rng.integers(3,6))
    extent=min(15.,max(.83,d*1.7 if hero else d*2.32))
    if uid=='ancestral':extent=15.
    candidates=boulders.query_ball_point([x,z],extent+1.4)
    phase=rng.uniform(0,6.28)
    near=[j for j in candidates if rocks[j][-1]<.58 and np.linalg.norm(np.array(rocks[j][2:5:2])-[x,z])<extent*.82]
    if near:phase=math.atan2(rocks[near[0]][4]-z,rocks[near[0]][2]-x)
    for j in range(count):
        theta=phase+j*math.tau/count+(rng.uniform(-.22,.22) if j else 0)
        n=26 if hero else 13 if heavy else 7
        r0=d*rng.uniform(.125,.225)
        length=extent*(rng.uniform(.65,1) if j else 1)
        t=np.linspace(0,1,n)
        def arc(start,length,theta,t):
            turn=theta+np.sin(t*5.3)*rng.uniform(-.32,.32)+rng.uniform(-.16,.16)*t
            return start+length*t[:,None]*np.stack([np.cos(turn),np.sin(turn)],axis=1)
        unit=np.array([np.cos(theta),np.sin(theta)])
        points=arc(np.array([x,z])+unit*(d*.21),length-d*.21,theta,t)
        for sub in range(3 if hero else 2 if heavy or j%3==0 else 1):
            if not sub:
                plan=points
                r=r0
            else:
                k=int(n*(.41 if sub==1 else .63))
                t=np.linspace(0,1,max(5,n//2))
                plan=arc(points[k],length*(.32 if sub==1 else .23),theta+(-.74 if sub==1 else .85),t)
                r=r0*(.32 if sub==1 else .19)
            ix=(plan[:,0]+300).astype(int)
            iz=(plan[:,1]+250).astype(int)
            if np.any((reserved[iz,ix]<.72)|(shore[iz,ix]<1.12)|(yy[iz,ix]<1.1)):
                if not sub:break
                continue
            y=terrain(plan[:,0],plan[:,1])[0]
            support=rock_support(plan,y,candidates)
            # Avoid disconnected arches at steep stone edges.
            if np.any(support-y>r*.8+.14):support=y.copy()
            over+=int(np.any(support-y>.04))
            rad=r*(.065+.935*(1-t)**1.27)*(1+.14*np.sin(14*t+theta))
            height=support+rad*(.18+.43*np.sin(10.*t+theta))-.02
            if sub:
                height[0]=main[k,1]
            else:
                height+=(1-t)**6*min(r0*1.44,2.16)
            if not sub:height=np.minimum(height,support+rad*.80)
            else:height[1:]=np.minimum(height[1:],support[1:]+rad[1:]*.73)
            height[-1]=y[-1]-rad[-1]-.035
            p=np.stack([plan[:,0],height,plan[:,1]],1)
            if not sub:main=p
            tube(region,p,rad,(10 if hero else 7 if heavy else 5) if not sub else 5,rng.uniform(-1.3,1.3))
            paths.append([uid,j,sub,np.round(np.column_stack((p,rad,y,support)),5).tolist()])
            for a,b,ra,rb in zip(p,p[1:],rad,rad[1:]):
                if min(ra,rb)<.132:continue
                region['colliders'].append([*a,*b,float((ra+rb)*.465)])
                segments+=1
        if j<3:leaves(region,x+unit[0]*length,z+unit[1]*length,12 if heavy else 6)
    if hero or rng.random()<.22:
        # Fallen twig and broken fork on the forest floor.
        t=np.linspace(0,1,6)
        p=arc(np.array([x,z])+unit*extent,.95,theta+.85,t)
        iy=(p[:,1]+250).astype(int);ix=(p[:,0]+300).astype(int)
        if (reserved[iy,ix]>1.).all() and (shore[iy,ix]>1.2).all() and (yy[iy,ix]>1.).all():
            y=terrain(p[:,0],p[:,1])[0]
            tube(region,np.stack([p[:,0],y+.016,p[:,1]],1),.032-t*.022,4,.2)
result=[]
with (OUT/'roots.bin').open('wb') as f:
    for (x,z),block in regions.items():
        parts=[]
        raw=io.BytesIO()
        for k in ['wood','leaves']:
            if not block[k]:continue
            offset=raw.tell()
            for stream in zip(*block[k]):
                buf=np.concatenate(stream)
                assert np.isfinite(buf).all()
                raw.write(np.asarray(buf,dtype='<f4').tobytes())
            parts.append([k,offset,len(buf)//3])
        if parts:
            cx,cz=x*32+16,z*32+16
            compressed=zlib.compress(raw.getvalue(),3)
            span=[f.tell(),len(compressed),raw.tell()]
            f.write(compressed)
            result.append([cx,float(terrain(np.array(cx),np.array(cz))[0]),cz,parts,np.round(block['colliders'],5).tolist(),span])
save(OUT/'regions.json',result)
save(CACHE/'rootpaths.json',paths)
(DOC/'rootpaths.json.gz').write_bytes(gzip.compress((CACHE/'rootpaths.json').read_bytes(),mtime=0))
report=dict(stems=len(set(q[0] for q in paths)),paths=len(paths),on_rock=over,colliders=segments,leaves=leaf_count,regions=len(result),bytes=(OUT/'roots.bin').stat().st_size)
print('PASS roots',report)
save(DOC/'roots.json',report)
