shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 13 local material slices: RGB albedo + height, RG normal slopes + roughness + AO.
uniform sampler2DArray albedo_height : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_rough_ao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ecology : filter_linear, repeat_disable;
uniform sampler2D tree_shade : filter_linear_mipmap, repeat_disable;
uniform float sea_level=0.0;
uniform int quality=1;
uniform bool reborn=false;
uniform vec4 clearings_017[4];
uniform sampler2D zones_017 : filter_linear_mipmap, repeat_disable;
uniform sampler2D leafy_017 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leafy_nra_017 : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;
varying vec2 masks;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
float blend_height(float w,float a,float b){return smoothstep(.08,.92,clamp(w+(b-a)*.42*w*(1.0-w)*4.0,0.0,1.0));}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);masks=UV2;}
void fragment(){
 vec3 n=normalize(wn);vec2 p=wp.xz;vec2 local=(p-vec2(-2500.0,-1250.0))/vec2(600,500)+vec2(.5);vec4 eco=texture(ecology,local);
 float broad=noise(p/32.0+vec2(7,3));float patch=noise(p/7.0+vec2(6,1))*.64+noise(p/1.9)*.36;
 float wet=clamp(max(masks.x,eco.b)*.90,0.0,1.0);float slope=1.0-clamp(n.y,0.0,1.0);
 float forest=smoothstep(.14,.62,eco.r)*(1.0-eco.g);
 float coast=1.0-smoothstep(1.1,7.5,wp.y-sea_level+(broad-.5)*3.0);
 float rock=smoothstep(.12,.43,slope+(broad-.5)*.07);
 // A continuous mix avoids material changes along hard moisture and canopy thresholds.
 float base_layer=3.0;
 vec2 uv=p/2.2;
 mat2 rotation=mat2(vec2(.8,.6),vec2(-.6,.8));
 vec2 rot=rotation*uv*.71+vec2(4.7,2.1);
 float roots=texture(tree_shade,local).r;
 float dirt=smoothstep(.50,.91,patch+eco.g*.18+forest*.03);
 float shade=clamp(forest*(.08+.40*patch)+roots*.88,0.0,1.0);
 vec4 a=texture(albedo_height,vec3(uv,3.0));
 vec4 b=texture(albedo_height,vec3(rot,0.0));
 vec4 ar=texture(normal_rough_ao,vec3(uv,3.0));
 vec4 br=texture(normal_rough_ao,vec3(rot,0.0));
 float w=blend_height(max(dirt,shade),a.a,b.a);
 vec3 rgb=mix(a.rgb,b.rgb,w);
 vec4 nr=mix(ar,br,w);
 vec2 planar=mix(ar.rg*2.0-1.0,transpose(rotation)*(br.rg*2.0-1.0),w);
 vec3 perturb=vec3(planar.x,0,planar.y);
 if(forest>.01){
  vec4 soil=texture(albedo_height,vec3(uv*1.12,2.0));
  vec4 moss=texture(albedo_height,vec3(uv*.93,4.0));
  float t=forest*smoothstep(.1,.82,1.0-patch)*.47;
  rgb=mix(rgb,mix(soil.rgb,moss.rgb,.68+wet*.27),t);
  vec3 litter=texture(albedo_height,vec3(rot*.8,7.0)).rgb;
  vec3 root_bed=texture(albedo_height,vec3(uv,5.0)).rgb;
  rgb=mix(rgb,mix(litter,root_bed,patch),roots*.78);
  rgb*=1.0-.35*roots-.08*forest;
  vec4 moss_nr=texture(normal_rough_ao,vec3(uv*.93,4.0));
  nr=mix(nr,moss_nr,t);
  perturb=mix(perturb,vec3(moss_nr.r*2.0-1.0,0,moss_nr.g*2.0-1.0),t);
 }
 float gravel=max(smoothstep(.66,.91,patch)*.78,smoothstep(.20,.58,wet)*.68);
 if(gravel>.005){
  float layer=wet>.39?1.0:6.0;
  vec4 stone=texture(albedo_height,vec3(rot*1.3,layer));
  vec4 rn=texture(normal_rough_ao,vec3(rot*1.3,layer));
  float t=blend_height(gravel,mix(a.a,b.a,w),stone.a);
  rgb=mix(rgb,stone.rgb,t);
  nr=mix(nr,rn,t);
  vec2 slope_uv=transpose(rotation)*(rn.rg*2.0-1.0);
  perturb=mix(perturb,vec3(slope_uv.x,0,slope_uv.y),t);
 }
 if(wet>.46){
  float t=smoothstep(.46,.89,wet);
  rgb=mix(rgb,texture(albedo_height,vec3(uv,12.0)).rgb,t);
  nr=mix(nr,texture(normal_rough_ao,vec3(uv,12.0)),t);
 }
 if(quality>0){
  vec4 c=texture(albedo_height,vec3(rot*1.21,3.0));
  rgb=mix(rgb,c.rgb,(1.0-w)*smoothstep(.17,.82,broad)*.35);
 }
 if(coast>.005){
  float t=1.0-smoothstep(.2,3.1,wp.y-sea_level);
  vec3 sand=mix(texture(albedo_height,vec3(p/2.8,8.0)).rgb,texture(albedo_height,vec3(p/2.8,9.0)).rgb,t);
  vec4 sn=mix(texture(normal_rough_ao,vec3(p/2.8,8.0)),texture(normal_rough_ao,vec3(p/2.8,9.0)),t);
  rgb=mix(rgb,sand,coast);
  nr=mix(nr,sn,coast);
  perturb=mix(perturb,vec3(sn.r*2.0-1.0,0,sn.g*2.0-1.0),coast);
 }
 if(rock>.015){vec3 weights=pow(abs(n),vec3(4));weights/=max(dot(weights,vec3(1)),.001);vec3 q=wp/4.3;float layer=wet+forest*.65+broad*.22>.58?11.0:10.0;
  vec4 x=texture(albedo_height,vec3(q.zy,layer));vec4 y=texture(albedo_height,vec3(q.xz,layer));vec4 z=texture(albedo_height,vec3(q.xy,layer));vec4 rx=texture(normal_rough_ao,vec3(q.zy,layer));vec4 ry=texture(normal_rough_ao,vec3(q.xz,layer));vec4 rz=texture(normal_rough_ao,vec3(q.xy,layer));
  vec4 stone=x*weights.x+y*weights.y+z*weights.z;float t=blend_height(rock,mix(a.a,b.a,w),stone.a);rgb=mix(rgb,stone.rgb,t);nr=mix(nr,rx*weights.x+ry*weights.y+rz*weights.z,t);
  vec3 rp=vec3(0,rx.g*2.0-1.0,rx.r*2.0-1.0)*weights.x+vec3(ry.r*2.0-1.0,0,ry.g*2.0-1.0)*weights.y+vec3(rz.r*2.0-1.0,rz.g*2.0-1.0,0)*weights.z;perturb=mix(perturb,rp,t);}
 float fine=1.0-smoothstep(25.0,125.0,length(VERTEX));
 if(quality>=1 && fine>.01){fine*=(1.0-rock)*(1.0-coast);vec4 dt=texture(normal_rough_ao,vec3(p/.54,base_layer));perturb+=vec3(dt.r*2.0-1.0,0,dt.g*2.0-1.0)*fine*.28;rgb*=mix(1.0,.89+.22*texture(albedo_height,vec3(p/.54,base_layer)).a,fine*.38);}
 if(reborn){
  vec4 zone=texture(zones_017,local);
  vec2 leaf_uv=rotation*uv*.84+vec2(.13,.75);
  vec4 leaf=texture(leafy_017,leaf_uv);
  vec4 leaf_nr=texture(leafy_nra_017,leaf_uv);
  float growth=clamp(.16+.58*zone.r+.34*zone.g+.24*(leaf.a-.5),0.,.85)*(1.-coast)*(1.-rock);
  growth=max(growth,.72*smoothstep(.30,.82,patch*.65+broad*.35)*(1.-coast)*(1.-rock));
  growth*=1.-zone.b*.83;
  rgb=mix(rgb,leaf.rgb*vec3(.79,1.03,.73),growth);
  nr=mix(nr,leaf_nr,growth);
  perturb=mix(perturb,vec3(leaf_nr.r*2.-1.,0.,leaf_nr.g*2.-1.),growth);
  rgb*=mix(vec3(1.),vec3(.59,.96,.54),zone.r*.67);
  float edge=zone.b*(.72+.28*patch);
  float tide=1.-smoothstep(25.24,25.96,wp.y+patch*.34);
  vec3 bank=mix(texture(albedo_height,vec3(p*.62,6.)).rgb,texture(albedo_height,vec3(p*.85,12.)).rgb,tide*.56);
  rgb=mix(rgb,bank*vec3(.83,.86,.74),edge*.82);
  rgb*=1.-.43*zone.a-.25*zone.g-.29*tide*edge;
  wet=max(wet,edge*tide);
  nr.b-=edge*tide*.21;
  // Break up the ground inside the four protected gameplay areas without adding obstacles.
  vec2 xz=p-vec2(-2500.,-1250.);
  float worn=0.;
  for(int i=0;i<4;i++){
   vec2 d=xz-clearings_017[i].xz;
   float radius=clearings_017[i].w;
   float path=abs(dot(d,vec2(.58,.815))+.52*sin(.4*d.x)+(broad-.5)*5.);
   float traffic=max(1.-smoothstep(.32,1.55,path),1.-smoothstep(.025,.27,length(d)/radius));
   float rim=1.-smoothstep(.70,1.19,(length(d)+4.*(patch-.5))/radius);
   worn=max(worn,rim*(.06+.48*traffic+.44*patch));
  }
  if(worn>.01){
   vec2 trail_uv=rot*.83+vec2(patch,broad)*.39;
   vec4 earth=texture(albedo_height,vec3(trail_uv,0.));
   vec4 rn=texture(normal_rough_ao,vec3(trail_uv,0.));
   float paths=smoothstep(.21,.94,worn+earth.a*.40-leaf.a*.32-.12);
   vec3 crumbs=texture(albedo_height,vec3(uv*.67+vec2(broad,patch)*.47,6.)).rgb;
   vec3 forest_floor=texture(albedo_height,vec3(rotation*rot*.57+patch*.21,7.)).rgb;
   vec3 trampled=mix(mix(earth.rgb,forest_floor,.24+.40*broad),crumbs,.13+.27*patch);
   rgb=mix(rgb,trampled*vec3(.82,.79,.66),paths*(1.-coast*.84)*.85);
   perturb=mix(perturb,vec3(rn.r*2.-1.,0.,rn.g*2.-1.),paths*.78);
   nr=mix(nr,rn,paths*.64);
  }
 }
 perturb-=n*dot(n,perturb);NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(n+perturb*mix(.53,.87,fine)));
 ALBEDO=rgb*mix(.92,1.10,broad)*mix(1.0,.82,wet*.55);ROUGHNESS=clamp(nr.b-wet*.10,.40,.98);AO=clamp(nr.a,.55,1.0);AO_LIGHT_AFFECT=.32;SPECULAR=.17+wet*.11;
}
