from pathlib import Path
import argparse,json,math,shutil
import numpy as np
from scipy import ndimage
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
def smooth(x):
 t=np.clip(x,0,1);return t*t*(3-2*t)
def field(r,u,v,n):
 a=np.zeros_like(u)
 for i in range(n):
  p=r.uniform(0,6.283,4);f=2.5*2**i;a+=(np.sin(f*u+p[0])*np.cos(f*v+p[1])+np.sin(f*(u*.65+v*.75)+p[2])*np.cos(f*(v*.65-u*.75)+p[3]))*.5**(i+1)
 return a
def gen(d,c,talus=None):
 n=c['resolution'];nx=math.ceil(d['width']/c['chunk_size']);nz=math.ceil(d['depth']/c['chunk_size']);u,v=np.meshgrid(np.linspace(-1,1,nx*n+1),np.linspace(-1,1,nz*n+1));r=np.random.default_rng(c['seed']+d['seed']);p=r.uniform(0,6.283,10);w=field(r,u,v,4);g=field(r,u,v,6);warp=field(r,v+2,u-1,4);sky=d['altitude']>0;style=d['style'];alt=d['altitude'];maxh=d['peak']-alt;depth=c['ocean_depth'];sea=c['sea_level']
 if sky:
  a=u*np.sqrt(1-v*v/2);b=v*np.sqrt(1-u*u/2);ang=np.arctan2(b,a);edge=.88+.065*np.sin(3*ang+p[0])+.045*np.cos(5*ang+p[1])+.025*np.sin(9*ang+p[2]);x=a*edge;z=b*edge;x=(x-x.min())/(x.max()-x.min())*d['width']-d['width']/2;z=(z-z.min())/(z.max()-z.min())*d['depth']-d['depth']/2;coast=1-np.maximum(abs(u),abs(v));taper=smooth(coast/.17)
 else:
  x=u*d['width']/2;z=v*d['depth']/2;a=u+.1*w;b=v+.1*warp;ang=np.arctan2(b,a);edge=.84+.075*np.sin(3*ang+p[0])+.055*np.cos(5*ang+p[1])+.025*np.sin(9*ang+p[2])+.035*g;coast=edge-np.hypot(a,b);coast-=(.26 if style in ('kingdom','cliffs','ice') else .12)*np.exp(-((u-.10-.08*v)/(.12 if style in ('cliffs','ice') else .2))**2-((v-.77)/.40)**2);coast=np.minimum(coast,.96-np.maximum(abs(u),abs(v)));lab,_=ndimage.label(coast>0);cnt=np.bincount(lab.ravel());cnt[0]=0;coast=np.where((coast>0)&(lab!=cnt.argmax()),-.025,coast);taper=smooth(coast/(.1 if style in ('cliffs','ice','volcano') else .22))
 ridge=np.exp(-((v-.19*np.sin(u*4+p[3])+.25*u)/.22)**2)*np.exp(-(u/.78)**4);ridge2=np.exp(-((u+.28+.25*v-.09*np.sin(6*v))/.21)**2)*np.exp(-((v+.13)/.65)**4);fold=.56+.22*np.sin(11*u+7*v+p[4])+.12*np.cos(19*v-8*u+p[5])+.1*w;rel=.21+.1*w+.08*g+.65*ridge*fold+.27*ridge2
 if style in ('plains','nomad','swamp','ruins'):rel=.17+.22*ridge+.15*ridge2+.13*w+.05*g
 if style=='swamp':rel=.10+.26*ridge+.1*w
 if style in ('ice','cliffs'):rel=.18+.8*ridge*(.78+.3*fold)+.6*ridge2*(.65+.3*fold)+.11*w
 if style=='volcano':
  rad=np.hypot(u+.13,v+.11);rel=.18+.82*np.exp(-((rad-.2)/.25)**2)-.57*np.exp(-(rad/.13)**4)+.25*ridge2+.08*g
 rel=np.maximum(.035,rel)
 if talus and (talus/(d['id']+'.npy')).is_file():
  f=np.load(talus/(d['id']+'.npy'),allow_pickle=False);assert f.ndim==2 and min(f.shape)>1 and np.isfinite(f).all() and f.max()>f.min();yy,xx=np.meshgrid(np.linspace(0,f.shape[0]-1,u.shape[0]),np.linspace(0,f.shape[1]-1,u.shape[1]),indexing='ij');f=ndimage.map_coordinates((f-f.min())/(f.max()-f.min()),[yy,xx],order=1);rel=.7*rel+.3*(.1+.9*f);d['talus_used']=True
 relief=rel*taper;relief=relief/relief.max()*maxh
 if sky:h=alt+relief;lower=alt-d['thickness']*smooth(coast/.55)*(.86+.12*g+.06*np.sin(9*u+p[6]))
 else:h=np.where(coast>0,sea+relief,sea-depth*smooth(-coast/.26));lower=None
 mks=[]
 for m in d['markers']:
  j=int(round((m['v']+1)/2*(h.shape[0]-1)));i=int(round((m['u']+1)/2*(h.shape[1]-1)))
  if not sky and h[j,i]<sea+2:
   land=np.argwhere(h>sea+max(3,maxh*.025));j,i=land[np.argmin((land[:,0]-j)**2+(land[:,1]-i)**2)]
  px,pz=x[j,i],z[j,i];blend=(1-smooth(np.hypot(x-px,z-pz)/m['radius']))*smooth(coast/.08)
  if not any(s in m['name'].lower() for s in ('caverna','habitat','praia','porto','naufr','minas','vestíg','passagens','masmorra','ninhos','ponte')):h=h*(1-blend)+h[j,i]*blend
  mks.append(dict(m,x=float(px),z=float(pz),j=int(j),i=int(i)))
 wet=np.zeros_like(h,dtype=bool);waters=[]
 if d['water']:
  lu,lv=(.12,-.22) if style!='volcano' else (-.13,-.11);j0=round((lv+1)/2*(h.shape[0]-1));i0=round((lu+1)/2*(h.shape[1]-1));lx,lz=x[j0,i0],z[j0,i0];rx=max(d['width']*.065,20);rz=max(d['depth']*.06,18);dist=((x-lx)/rx)**2+((z-lz)/rz)**2;level=max(alt+maxh*.11,alt+(h[j0,i0]-alt)*.83)
  if style=='swamp':level=sea+max(3,maxh*.10)
  if style=='volcano':level=alt+maxh*.22
  ld=max(1,min(20,maxh*.04));bowl=level-ld*(1-np.clip(dist,0,1));blend=1-smooth((dist-.72)/1.25);h=h*(1-blend)+bowl*blend;lake=dist<.86;h=np.where(lake,np.minimum(h,level-.45),h);wet|=lake
  pts=[[float(lx+rx*.88*np.cos(t)),float(level),float(lz+rz*.88*np.sin(t))] for t in np.linspace(0,2*np.pi,64,endpoint=False)];waters.append(dict(kind='lava' if style=='volcano' else 'lake',center=[float(lx),float(level),float(lz)],points=pts))
  if style!='volcano' and d['id']!='nomade':
   path=[];end=h.shape[0]-2
   for j in range(j0,end+1):
    t=(j-j0)/max(1,end-j0);i=round((lu+.07*np.sin(t*8)*np.sin(np.pi*t)+1)/2*(h.shape[1]-1))
    if not sky and j>j0+2 and coast[j,i]<-.015:break
    path.append((j,i))
   if len(path)>3:
    wp=[];width=max(8,min(d['width'],d['depth'])*.012);endy=alt+.1 if sky else sea+.1
    for k,(j,i) in enumerate(path):
     yy=level+(endy-level)*k/(len(path)-1);cx,cz=x[j,i],z[j,i];rd=abs(x[j]-cx);bl=1-smooth(rd/(width*3.5));band=rd<width*1.1
     if sky:bl*=smooth(coast[j]/.025);band&=coast[j]>.008
     h[j]=h[j]*(1-bl)+np.minimum(h[j],yy-ld*.4)*bl;h[j,band]=np.minimum(h[j,band],yy-.5);wet[j,band]=True;wp.append([float(cx),float(yy),float(cz),float(width*.6)])
    waters.append(dict(kind='river',points=wp))
    if sky:waters.append(dict(kind='waterfall',points=[wp[-1],[wp[-1][0],sea,wp[-1][2]+8,wp[-1][3]]]))
 if sky:h=np.where(coast<1e-8,alt,h);lower=np.where(coast<1e-8,h,np.minimum(lower,h-.5))
 else:h[[0,-1],:]=sea-depth;h[:,[0,-1]]=sea-depth
 points=np.stack([x,h,z],axis=-1).astype('<f4');bottom=np.stack([x,lower,z],axis=-1).astype('<f4') if sky else None
 for m in mks:m['y']=float(h[m.pop('j'),m.pop('i')])
 meta=dict(d,nx=nx,nz=nz,cols=h.shape[1],rows=h.shape[0],min_y=float(min(h.min(),lower.min()) if sky else h.min()),max_y=float(h.max()),markers=mks,waters=waters,land_area_km2=float((h>sea).mean()*d['width']*d['depth']/1e6) if not sky else None)
 return meta,points,bottom,wet
def maps(dest,stats,cfg):
 import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
 from matplotlib.colors import ListedColormap
 lim=cfg['world_size']/2;bs={b['id']:b for b in json.loads((ROOT/'resources/biomes.json').read_text())};docs=dest/'maps';docs.mkdir()
 for mode in ['world','biomes','altitudes','topographic','sky']:
  fig,ax=plt.subplots(figsize=(10,10));ax.set_facecolor('#23465b');ax.set_xlim(-lim,lim);ax.set_ylim(lim,-lim);ax.set_aspect('equal');ax.set_xlabel('X (m)');ax.set_ylabel('Z (m)');ax.grid(alpha=.15)
  for m,p,b,w in stats:
   sky=m['altitude']>0
   if mode=='sky' and not sky:continue
   if mode not in ('sky','world','altitudes') and sky:continue
   h=p[:,:,1];xx=p[:,:,0]+m['x'];zz=p[:,:,2]+m['z'];hh=np.ma.masked_where(h<=cfg['sea_level'],h) if not sky else h
   if mode=='biomes':ax.pcolormesh(xx[::2,::2],zz[::2,::2],np.ma.masked_where(h[::2,::2]<=cfg['sea_level'],np.ones_like(h[::2,::2])),cmap=ListedColormap([bs[m['biome']]['color']]),shading='nearest')
   elif mode=='topographic':ax.contourf(xx[::2,::2],zz[::2,::2],hh[::2,::2],levels=12,cmap='terrain');ax.contour(xx[::4,::4],zz[::4,::4],hh[::4,::4],levels=7,colors='#222222',linewidths=.35)
   elif mode=='altitudes':ax.pcolormesh(xx[::3,::3],zz[::3,::3],hh[::3,::3],vmin=0,vmax=3500,cmap='terrain',shading='nearest')
   elif not sky:ax.pcolormesh(xx[::2,::2],zz[::2,::2],hh[::2,::2],cmap='terrain',shading='nearest')
   else:ax.plot(np.r_[xx[0],xx[:,-1],xx[-1,::-1],xx[::-1,0]],np.r_[zz[0],zz[:,-1],zz[-1,::-1],zz[::-1,0]],color='#d4dceb',lw=1.4,ls='--')
   ax.text(m['x'],m['z'],m['name'],ha='center',va='center',fontsize=7,color='white',bbox=dict(fc='#172c36',alpha=.7,pad=2,ec='none'))
  ax.set_title({'world':'Projeto Thais — mapa mestre (16 ilhas)','biomes':'Biomas predominantes por ilha','altitudes':'Altitude (m) — escala comum 0–3500','topographic':'Mapa topográfico — curvas por ilha','sky':'Ilhas nas nuvens — projeção horizontal'}[mode]);fig.tight_layout();fig.savefig(docs/(mode+'.png'),dpi=120);plt.close(fig)
 fig,ax=plt.subplots(figsize=(13,5))
 for m,p,b,_ in stats:
  ax.scatter(p[::6,::6,0]+m['x'],p[::6,::6,1],s=.7,label=m['name']);
  if b is not None:ax.scatter(b[::6,::6,0]+m['x'],b[::6,::6,1],s=.5,color='#777777')
 ax.axhline(0,color='steelblue');ax.set(xlabel='X (m)',ylabel='Y (m)',title='Projeção lateral X/Y (Z colapsado)',xlim=(-lim,lim));ax.legend(ncol=4,fontsize=6,loc='upper left');fig.tight_layout();fig.savefig(docs/'side.png',dpi=120);plt.close(fig)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--island');ap.add_argument('--talus-heightmaps',type=Path);args=ap.parse_args();cfg=json.loads((ROOT/'resources/world.json').read_text());assert cfg['resolution'] in (32,64,128) and cfg['world_size']>0
 out=ROOT/'generated';versions=out/'snapshots';versions.mkdir(parents=True,exist_ok=True);current=out/'active.json';old=json.loads(current.read_text())['snapshot'] if current.exists() else None
 if args.island:
  assert old and args.island in [d['id'] for d in cfg['islands']];prev=json.loads((out/old/'manifest.json').read_text());assert all(cfg[k]==prev[k] for k in ('resolution','chunk_size','world_size','ocean_depth','seed','sea_level')),'Mudou configuração global: regenere tudo.'
 num=1
 while (versions/f'v{num:03}').exists():num+=1
 dest=versions/f'v{num:03}';dest.mkdir();allmeta=[];stats=[]
 for d in cfg['islands']:
  id=d['id'];folder=dest/id;folder.mkdir()
  if args.island and id!=args.island:
   meta=next(x for x in prev['islands'] if x['id']==id)
   for f in (out/old/id).iterdir():shutil.copy2(f,folder/f.name)
   raw=np.fromfile(folder/'top.bin',dtype='<f4').reshape(meta['rows'],meta['cols'],3);wet=np.fromfile(folder/'wet.bin',dtype=np.uint8).reshape(meta['rows'],meta['cols']).astype(bool);bottom=np.fromfile(folder/'bottom.bin',dtype='<f4').reshape(raw.shape) if meta['altitude']>0 else None
  else:
   meta,raw,bottom,wet=gen(dict(d),cfg,args.talus_heightmaps);raw.tofile(folder/'top.bin');wet.astype(np.uint8).tofile(folder/'wet.bin')
   if bottom is not None:bottom.tofile(folder/'bottom.bin')
   h=raw[:,:,1];lo,hi=float(h.min()),float(h.max());Image.fromarray(np.round((h-lo)/max(1e-8,hi-lo)*65535).astype(np.uint16)).save(folder/'height16.png');meta['heightmap_range']=[lo,hi]
  allmeta.append(meta);stats.append((meta,raw,bottom,wet));print(id,meta['nx']*meta['nz'],'chunks',meta['min_y'],meta['max_y'],flush=True)
 manifest=dict(cfg,islands=allmeta,snapshot='snapshots/'+dest.name);(dest/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2));maps(dest,stats,cfg);from refine_hydrology import build_snapshot;build_snapshot(dest);from bake_vegetation import build as bake_vegetation;bake_vegetation(dest);tmp=out/'active.tmp';tmp.write_text(json.dumps(dict(snapshot=manifest['snapshot'])));tmp.replace(current);print('Snapshot ativo:',manifest['snapshot'])
if __name__=='__main__':main()
