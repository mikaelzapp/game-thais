"""Cook the physical profiles and close the 01.7A manifest over validated sidecars."""
from import_forest_017a import *
from nomade_ground import terrain
from process_forest_017a import section
from math import sin,cos
v=load(CONF/'manifest_017a.json')['variants']
allowed=set(v)-set(load(DOC/'distribution.json')['excluded'])
data=load(OUT/'instances.json')
marks=load(CACHE/'landmarks.json')
def screen(name,x,z,t,tx,tz,ty):
    cameras[name]=[x,round(float(terrain(np.asarray(x),np.asarray(z))[0])+t,4),z,tx,ty,tz]
cameras={}
def shot(name,ref,eye,target):
    _,x,y,z,*_=marks[ref]
    screen(name,x+eye[0],z+eye[2],eye[1],x+target[0],z+target[2],y+target[1])
shot('Árvore Ancestral do Nômade','ancestral',[17,29,56],[0,24,0])
shot('Raízes da Ancestral','ancestral',[-9,2.,11],[0,2,1])
shot('Tronco ancestral','ancestral',[-12,2.15,3],[0,5,0])
shot('Cavidade natural','fenda',[-2,1.85,-9],[0,2.4,0])
shot('Sentinela do oeste','vigia',[38,23,43],[0,20,0])
shot('Carvalho centenário','oco',[7,3,10],[0,7,0])
shot('Bosque de bétulas','betula',[10,2.7,-12],[0,4.6,0])
shot('Pomar','pomar',[3,2.1,4.7],[0,2.4,0])
shot('Cerejeiras','cereja',[1,3.1,4.5],[0,3.2,0])
shot('Floração na encosta','ancestral',[16,1.05,6],[12,.35,4])
screen('Lago e carvalhos',67,-85,5.3,32,-49,25)
screen('Sub-bosque',56,-8,1.9,59,-15,24)
screen('Floresta densa',-116,8,2.45,-153,19,35)
screen('Panorama',-62,23,165,-52,-37,24)
shot('Escala humana','ancestral',[2,2.1,12],[0,2.65,1])
for index,angle in [(0,3),(1,11),(3,7),(4,9),(5,7),(7,0)]:
    # Fixed framing from a local twelve-angle inspection sweep.
    name=list(cameras)[index]
    a=cameras[name]
    dist={0:56,1:14,3:10,4:54,5:14,7:4.2}[index]
    x,z=a[3]+dist*sin(angle*3.141592653589793/6),a[5]+dist*cos(angle*3.141592653589793/6)
    y=a[4]+10 if index in (0,4) else float(terrain(np.asarray(x),np.asarray(z))[0])+(3.7 if index in (1,5) else 2.2)
    cameras[name]=[round(x,5),round(y,5),round(z,5),*a[3:]]
# Lower trunk sections in local metres. Follow taper and lean, ignoring isolated twigs.
profiles={}
for name in sorted(allowed):
    entry=v[name]
    if entry['kind']!='tree':continue
    b=(OUT/(name+'.bin')).read_bytes()
    mat,ofs,n=entry['lods'][0][0]
    p=np.frombuffer(b,'<f4',n*9,ofs).reshape(-1,3,3)
    if name.startswith('birch_'):
        _,off,n=entry['lods'][0][1]
        p=np.concatenate([p,np.frombuffer(b,'<f4',n*9,off).reshape(-1,3,3)])
    h,d=entry['height'],entry['diam']
    lower=np.array([0.,0.])
    profile=[]
    for q in [.012,.065,.135,.22,.33,.46]:
        if q>.22 and h>34:break
        y=q*h
        crop=np.linalg.norm(p.mean(1)[:,[0,2]]-lower,axis=1)<(d*1.56+h*.039)
        hit=section(p[crop],y)
        radius=.5*d*max(.66,1.-q)
        if hit is not None:
            mid,w=hit
            if np.linalg.norm(mid-lower)<max(d*.62,h*.038):
                lower=mid
                radius=np.clip(w*.48,radius*.68,radius*(1.52 if q<.1 else 1.14))
        profile.append([float(lower[0]),float(lower[1]),float(radius)])
    profiles[name]=profile
physics=collections.defaultdict(list)
for row in data:
    name,x,y,z,yaw,k,h,d,uid,kind=row
    if kind=='shrub':continue
    loc=physics[(int(x//24),int(z//24))]
    def world(a,b,c):
        return [x+k*(a*cos(yaw)+c*sin(yaw)),y+b,z+k*(c*cos(yaw)-a*sin(yaw))]
    if kind=='log':
        lo,hi=v[name]['bounds']
        loc.append(world(lo[0]+h*.4,.29*h,0)+world(hi[0]-h*.4,.29*h,0)+[h*.355,uid])
        continue
    pr=profiles[name]
    y0=-min(h*.1,.27)
    stations=[(0.,y0,0.)]+[(pr[i][0],q*h,pr[i][1]) for i,q in enumerate([.012,.065,.135,.22,.33,.46]) if i<len(pr)]
    # Merge the lowest two samples. Colliders are Y-up, just like the visuals.
    stations.pop(1)
    if h<4:stations=[stations[0],stations[3],(pr[-1][0],.67*h,pr[-1][1])]
    for j,(start,end) in enumerate(zip(stations,stations[1:])):
        r=max(.025,pr[min(j,len(pr)-1)][2]*k)
        if j==0:r=np.clip(r,d*.475,d*.54)
        elif h>34:r=min(r,d*.49)
        loc.append(world(*start)+world(*end)+[r,uid])
    if h>=39:
        # Buttress contacts at the collar only. The crown remains open.
        for j in range(5):
            a=1.256637*j
            axis=np.array([cos(a),sin(a)])*d/k
            ax,az=axis
            loc.append(world(ax*.44,-.25,az*.44)+world(ax*.34,d*.36,az*.34)+[d*.135,uid])
save(OUT/'collisions.json',[[x*24+12,z*24+12,[[round(float(n),5) for n in a[:7]]+[a[-1]] for a in rows]] for (x,z),rows in physics.items()])
paths=[CONF/'manifest_017a.json',CONF/'portraits.json',OUT/'portraits_leaf.png',OUT/'instances.json',OUT/'roots.bin',OUT/'regions.json',OUT.parent/'reborn/objects.json',CONF.parent/'reborn/landscape_017.json',OUT/'collisions.json',OUT/'details.json',OUT/'fruit.json']
save(CONF/'forest_017a.json',dict(island='nomade',version='01.7A',instances=len(data),approved=sorted(allowed),profiles=profiles,cameras=cameras,hashes={'res://'+a.relative_to(ROOT).as_posix():digest(a) for a in paths}))
print('PASS sealed',len(allowed),'variants',sum(map(len,physics.values())),'trunk and log shapes',len(cameras),'cameras')