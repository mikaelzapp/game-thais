"""Build versioned water geometry alongside immutable terrain snapshots (no Godot required)."""
from pathlib import Path
import argparse, hashlib, heapq, json, shutil, tempfile
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
ROOT = Path(__file__).resolve().parents[1]
VERSION = 'hydro_v1'
EPS = 0.02
OFFSET = 0.015

def topo(n, level):
    step = 1 << level; w = n+1; s=[]; lookup={}; triangles=[]
    for z in range(w):
        for x in range(w):
            if x in (0,n) or z in (0,n) or (x%step==0 and z%step==0):
                lookup[z*w+x]=len(s); s.append((x,z))
    def tri(a,b,c): triangles.append((lookup[a],lookup[b],lookup[c]))
    for z in range(step,n-step,step):
        for x in range(step,n-step,step):
            a=z*w+x; b=a+step*w; tri(a,a+step,b); tri(b,a+step,b+step)
    for side in range(4):
        o=[0,n,n*w+n,n*w][side]; a=[1,w,-1,-w][side]; inn=[w,-1,-w,1][side]; inner=o+step*inn
        for x in range(n):
            at=o+x*a; anchor=max(step,min(n-step,x-x%step)); tri(at,at+a,inner+anchor*a)
        for x in range(step,n-step,step):
            at=inner+x*a; tri(at,o+(x+step)*a,at+step*a)
    return np.array(s),np.array(triangles)

def lake_field(p, body):
    h=p[:,:,1].astype(float); x,original,z=body['center']; pts=np.array(body['points']); rx=np.ptp(pts[:,0])/2; rz=np.ptp(pts[:,2])/2
    r=np.hypot((p[:,:,0]-x)/rx,(p[:,:,2]-z)/rz)
    # Conservative 8-neighbour priority flood from an outer ring. Pick the deepest
    # actual enclosed depression, not the lowest point of the draining channel.
    spill=np.full(h.shape,np.inf); q=[]
    for j,i in np.argwhere((r>=1.25)&(r<1.6)):
        spill[j,i]=h[j,i]; heapq.heappush(q,(float(h[j,i]),int(j),int(i)))
    while q:
        val,j,i=heapq.heappop(q)
        if val!=spill[j,i]: continue
        for dj,di in ((0,1),(1,0),(-1,0),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)):
            k,l=j+dj,i+di
            if 0<=k<h.shape[0] and 0<=l<h.shape[1] and r[k,l]<1.25:
                nv=max(val,float(h[k,l]))
                if nv<spill[k,l]: spill[k,l]=nv; heapq.heappush(q,(nv,k,l))
    depth=np.where((r<.9)&np.isfinite(spill),np.minimum(spill,original)-h,-np.inf)
    j,i=np.unravel_index(depth.argmax(),h.shape); maxdepth=float(depth[j,i]); result=np.full(h.shape,-1.0)
    if not np.isfinite(maxdepth) or maxdepth<=.08:
        return result, {'kind':body['kind'],'original_level':original,'status':'no_closed_basin','level':None,'wet_vertices':0}
    level=min(float(spill[j,i]),float(original))-min(.08,maxdepth*.12)
    d=level-h
    labels,_=ndimage.label((d>EPS)&(r<1.25),structure=np.ones((3,3),int)); lab=labels[j,i]; wet=(labels==lab)&(lab!=0)
    # Outside the selected connected basin, prevent rendering independent ponds.
    # Adjacent below-level samples are necessarily connected under the 8-neighbour rule.
    result=np.where(wet,d,np.minimum(d,-EPS)); result=np.where(r<1.6,result,-1.0)
    return result, {'kind':body['kind'],'original_level':round(original,4),'level':round(level,4),'spill':round(float(spill[j,i]),4),'max_depth':round(float((level-h)[wet].max()),4),'wet_vertices':int(wet.sum()),'status':'shallow' if maxdepth<1.2 else 'ok'}

def river_field(p, body, lake_level, sky, sea):
    h=p[:,:,1].astype(float); path=np.array(body['points'],float); tree=cKDTree(p[:,:,[0,2]].reshape(-1,2)); near=tree.query(path[:,[0,2]])[1]; bed=h.ravel()[near]
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path[:,[0,2]],axis=0),axis=1))]
    # Start at the corrected lake; cap excessive depth and keep the centreline descending.
    delta=max(0,path[0,1]-(lake_level if lake_level is not None else path[0,1])); scale=max(50,path[0,3]*4)
    level=np.minimum(path[:,1]-delta*np.exp(-dist/scale),bed+np.maximum(1,np.minimum(8,path[:,3]*.30)))
    if sky:
        # A floating island rim is at its reference altitude; allow a small
        # local increase in depth rather than terminating below that outlet.
        level=np.maximum(level,float(p[-1,0,1])+.08)
    level=np.minimum.accumulate(level)
    if sky:
        j,i=np.unravel_index(int(near[-1]),h.shape); lip=p[-1,i].astype(float)
        if lip[2]>path[-1,2]+.01:
            path=np.vstack([path,[lip[0],lip[1]+.08,lip[2],path[-1,3]]]); level=np.r_[level,min(level[-1],lip[1]+.08)]
    zz=p[:,:,2]; xx=p[:,:,0]; cx=np.interp(zz,path[:,2],path[:,0]); width=np.interp(zz,path[:,2],path[:,3]); target=np.interp(zz,path[:,2],level)
    # Signed depth reaches zero at the banks; no artificial floating ribbon edges.
    margin=np.minimum(width-np.abs(xx-cx),zz-path[0,2]+width*.4)
    if not sky: margin=np.minimum(margin,path[-1,2]+width*.4-zz)
    d=np.minimum(target-h,margin*.32); d=np.where((zz>=path[0,2]-width*.4)&(zz<=path[-1,2]+width*.4),d,-1.)
    # The ocean already covers water below sea level.
    if not sky: d=np.where(target>sea+.025,d,-1.)
    count=int(np.count_nonzero(level[:len(bed)]-bed>EPS)); info={'kind':'river','samples':len(bed),'wet_center_samples':count,'dry_center_samples':len(bed)-count,'monotonic_centerline':bool(np.all(np.diff(level)<=1e-8)),'start_level':round(float(level[0]),4),'end_level':round(float(level[-1]),4)}
    return d,info

def clipped(p, dep, triangles):
    """Clip each triangle in barycentric space against signed depth. No new XZ outside terrain."""
    t=triangles[np.any(dep[triangles]>EPS,axis=1)]
    if len(t)==0: return np.empty((0,3),np.float32),0.,0.
    pd=p[t].astype(float); dd=dep[t].astype(float)-EPS
    full=np.all(dd>=0,axis=1); out=[]; max_depth=0.; min_depth=np.inf
    if full.any():
        a=pd[full].copy(); a[:,:,1]+=dd[full]+EPS+OFFSET;out.append(a.reshape(-1,3)); max_depth=max(max_depth,float(dd[full].max()+EPS));min_depth=min(min_depth,float(dd[full].min()+EPS))
    for a,b in zip(pd[~full],dd[~full]):
        poly=[]
        for i in range(3):
            j=(i+1)%3
            if b[i]>=0: poly.append((a[i],b[i]+EPS))
            if (b[i]>=0)!=(b[j]>=0):
                f=b[i]/(b[i]-b[j]);poly.append((a[i]+f*(a[j]-a[i]),EPS))
        for i in range(1,len(poly)-1):
            vv=[poly[0],poly[i],poly[i+1]]; arr=np.array([v[0] for v in vv]); ds=np.array([v[1] for v in vv]);arr[:,1]+=ds+OFFSET
            if np.linalg.norm(np.cross(arr[1]-arr[0],arr[2]-arr[0]))>1e-7:
                out.append(arr);max_depth=max(max_depth,float(ds.max()));min_depth=min(min_depth,float(ds.min()))
    return (np.concatenate(out).astype('<f4') if out else np.empty((0,3),np.float32)),max_depth,min_depth

def waterfall_edge(p,d,xs,zs,sea):
    # Last row is the actual mesh boundary. Use exactly the wet edge segment,
    # not an arbitrary point inside the floating island.
    if len(xs)<2 or len(zs)<2: return np.empty((0,3),np.float32)
    out=[]; z=zs[-1]
    if z!=p.shape[0]-1: return np.empty((0,3),np.float32)
    for x0,x1 in zip(xs[:-1],xs[1:]):
        a,b=p[z,[x0,x1]].astype(float); da,db=d[z,[x0,x1]]-EPS
        if max(da,db)<=0: continue
        if da<0: a=a+(b-a)*(-da/(db-da));da=0.
        elif db<0: b=a+(b-a)*(da/(da-db));db=0.
        a[1]+=da+EPS+OFFSET;b[1]+=db+EPS+OFFSET
        if min(a[1],b[1])<=sea+.2: continue
        direction=(a+b)/2-(p[max(0,z-2),x0]+p[max(0,z-2),x1])/2;direction[1]=0
        direction/=max(1e-8,np.linalg.norm(direction)); c=b+direction*12;e=a+direction*12;c[1]=sea+.08;e[1]=sea+.08
        out.extend([a,b,e,b,c,e])
    return np.asarray(out,dtype='<f4').reshape(-1,3)

def build_snapshot(snapshot, dest=None):
    snapshot=Path(snapshot); m=json.loads((snapshot/'manifest.json').read_text()); n=m['resolution']; sea=m['sea_level']; layouts=[topo(n,l) for l in range(4)]
    dest=Path(dest) if dest else ROOT/'generated'/'hydrology'/snapshot.name
    dest.parent.mkdir(parents=True,exist_ok=True); tmp=Path(tempfile.mkdtemp(prefix=dest.name+'_',dir=dest.parent)); report={'version':VERSION,'snapshot':m['snapshot'],'islands':[]}
    try:
        for island in m['islands']:
            id=island['id']; folder=tmp/id; folder.mkdir(); src=snapshot/id/'top.bin'; p=np.fromfile(src,dtype='<f4').reshape(island['rows'],island['cols'],3);sky=island['altitude']>0
            fields={}; infos=[]; lake_level=None; has_fall=False
            for body in island['waters']:
                kind=body['kind']
                if kind in ('lake','lava'):
                    dep,info=lake_field(p,body); key='lava' if kind=='lava' else 'fresh';fields[key]=np.maximum(fields.get(key,-np.inf),dep);infos.append(info)
                    if kind=='lake':lake_level=info['level']
                elif kind=='river':
                    dep,info=river_field(p,body,lake_level,sky,sea);
                    if 'fresh' in fields:
                        lake=fields['fresh']; lw=lake>EPS; rw=dep>EPS
                        # Select the nearest wet feature for signed dry bank values;
                        # the lake retains its flat plane where it meets the river.
                        dl=ndimage.distance_transform_edt(~lw); dr=ndimage.distance_transform_edt(~rw)
                        fields['fresh']=np.where(lw,lake,np.where(rw,dep,np.where(dl<=dr,lake,dep)))
                    else:fields['fresh']=dep
                    infos.append(info)
                elif kind=='waterfall':has_fall=True
            # Wetness mask for terrain shader: shoreline influence, independent from old vegetation mask.
            wet=np.zeros(p.shape[:2],bool)
            for f in fields.values():wet|=f>EPS
            if wet.any():
                dy=island['depth']/(p.shape[0]-1); dx=island['width']/(p.shape[1]-1); dist=ndimage.distance_transform_edt(~wet,sampling=(dy,dx)); mask=np.exp(-dist/18.)
            else:mask=np.zeros(p.shape[:2])
            np.round(mask*255).astype('u1').tofile(folder/'wetness.bin')
            index={}; count=0; maxdep=0.; mindep=np.inf; kinds={}; levels=[0]*4; falls=0
            with (folder/'water.bin').open('wb') as fp:
                def save(key,kind,vertices):
                    nonlocal count
                    if not len(vertices):return
                    index.setdefault(key,{})[kind]=[count,len(vertices)];vertices.astype('<f4').tofile(fp);count+=len(vertices);kinds[kind]=kinds.get(kind,0)+len(vertices)//3
                def mesh(key,x0,z0,sx,sz,level,proxy=False):
                    nonlocal maxdep,mindep,falls
                    samples,tris=layouts[0 if proxy else level];xs=x0+np.floor(samples[:,0]*sx/n+.5).astype(int);zs=z0+np.floor(samples[:,1]*sz/n+.5).astype(int);points=p[zs,xs]
                    for kind,f in fields.items():
                        dep=f[zs,xs];a,high,low=clipped(points,dep,tris);save(key,kind,a)
                        if len(a):maxdep=max(maxdep,high);mindep=min(mindep,low)
                    if has_fall and 'fresh' in fields and z0+sz==p.shape[0]-1:
                        edge_x=np.unique(xs[zs==p.shape[0]-1]);edge_z=np.unique(zs);a=waterfall_edge(p,fields['fresh'],edge_x,edge_z,sea);save(key,'waterfall',a)
                        if level==0 and not proxy:falls+=len(a)//6
                if fields:
                    for tz in range(island['nz']):
                        for tx in range(island['nx']):
                            x0,z0=tx*n,tz*n
                            if not any(np.any(f[z0:z0+n+1,x0:x0+n+1]>EPS) for f in fields.values()):continue
                            for l in range(4):
                                key=f'{tx}_{tz}_{l}';mesh(key,x0,z0,n,n,l);levels[l]+=int(key in index)
                    mesh('proxy',0,0,p.shape[1]-1,p.shape[0]-1,0,True)
            meta={'version':VERSION,'terrain_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'vertex_count':count,'index':index};(folder/'index.json').write_text(json.dumps(meta,separators=(',',':')))
            entry={'id':id,'features':infos,'vertices':count,'triangles_all_lods_and_proxy':kinds,'wet_chunks_per_lod':levels,'waterfall_segments_lod0':falls,'min_depth':round(mindep,4) if np.isfinite(mindep) else None,'max_depth':round(maxdep,4)};report['islands'].append(entry)
            print(id,'vertices',count,'waterfall segments',falls,'features',infos,flush=True)
        (tmp/'report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2));
        # Install after complete generation; preserve a previous sidecar if replaced.
        if dest.exists():
            backup=dest.with_name(dest.name+'_previous');i=1
            while backup.exists():backup=dest.with_name(dest.name+f'_previous{i}');i+=1
            dest.rename(backup)
        tmp.rename(dest)
    except BaseException:
        shutil.rmtree(tmp,ignore_errors=True);raise
    return report

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--snapshot',type=Path);args=parser.parse_args();snap=args.snapshot or ROOT/'generated'/json.loads((ROOT/'generated'/'active.json').read_text())['snapshot'];build_snapshot(snap)
