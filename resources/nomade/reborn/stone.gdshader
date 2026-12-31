shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://resources/nomade/graphics/field.gdshaderinc"
uniform float rock_detail18=1.;
uniform float displacement18=1.;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm_tex : filter_linear_mipmap;
uniform sampler2D moss : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_nra : filter_linear_mipmap, repeat_enable;
uniform sampler2D lichen : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lichen_nra : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
varying float height;
varying float seed;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 if(active18){
  vec3 rel=wp-MODEL_MATRIX[3].xyz;
  float radius=length(rel);
  float far_limit=20.+float(tier18)*14.;
  float fade=1.-smoothstep(far_limit*.55,far_limit,length(CAMERA_POSITION_WORLD-wp));
  if(fade>.001){
   vec3 q=wp*.92;
   float coarse=fbm18(q);
   float ridge=1.-smoothstep(0.,.071,fault18(q*1.67+coarse*.28));
   float relief=(coarse-.46)*.128-ridge*.027+(value18(q*8.)-.5)*.018;
   vec3 outward=normalize(rel+vec3(.0001));
   vec3 delta=outward*clamp(relief*displacement18,-.053,.053)*fade*smoothstep(.04,.62,radius)*(tier18==0?.38:1.);
   delta*=smoothstep(.01,.27,VERTEX.y*length(MODEL_MATRIX[1].xyz));
   VERTEX+=inverse(mat3(MODEL_MATRIX))*delta;
   wp+=delta;
  }
 }
 height=VERTEX.y*length(MODEL_MATRIX[1].xyz);
 seed=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(1.47,4.33)))*113.);
}
void fragment(){
 if((CAMERA_VISIBLE_LAYERS & 262144u)==0u && wp.y<25.26)discard;
 vec2 q=wp.xz*.73+wp.y*vec2(.17,.14);
 vec4 m=texture(moss,q);
 vec4 l=texture(lichen,q*.61);
 vec2 st=UV;
 float close18=1.-smoothstep(4.,tier18>1?23.:13.,length(VERTEX));
 if(active18 && tier18>0 && close18>.01){
  vec2 ray=vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL));
  vec2 duv=ray*.007*close18/max(.24,dot(NORMAL,VIEW));
  for(int i=0;i<6;i++){
   if(float(i)/6.>1.-textureLod(moss,q-st+UV,1.).a)break;
   st-=duv/6.;
  }
 }
 vec3 base=texture(albedo_tex,st).rgb;
 vec3 arm=texture(arm_tex,UV).rgb;
 float wet=(1.-smoothstep(25.18,25.72,wp.y))*(1.-smoothstep(31.,42.,distance(wp.xz,origin18+vec2(37.5,-54.69))));
 float ratio=smoothstep(.24,.77,seed);
 float amount=smoothstep(.65,1.15,wn.y*.55+mix(l.a,m.a,ratio)*.65+seed*.3)*.86;
 vec4 extra=mix(texture(lichen_nra,q*.61),texture(moss_nra,q),ratio);
 vec3 cover=mix(l.rgb,m.rgb,ratio);
 float contact=mix(.73,1.,smoothstep(.0,.56,height));
 float projected=0.;
 if(active18 && close18>.001){
  vec3 grain=texture(noise18,q*.57).rgb;
  vec3 strata=wp*vec3(.82,1.64,.86)+grain*.087+grain.x*.05;
  float fracture=(1.-smoothstep(.001,.031,fault18(strata*1.55)))*smoothstep(.15,.64,grain.x+.21*grain.y);
  float bedding=sin(wp.y*42.+wp.x*5.+grain.z*2.);
  float wear=clamp(close18*rock_detail18,0.,1.);
  // Scanned side walls have long UV seams. Project mineral layers in metres.
  vec3 w=pow(abs(wn),vec3(5.));
  w/=max(dot(w,vec3(1.)),.001);
  vec3 stone=wp*.585+vec3(seed*.83)+.021*grain;
  vec3 mineral=texture(lichen,stone.zy).rgb*w.x+texture(lichen,stone.xz).rgb*w.y+texture(lichen,stone.xy).rgb*w.z;
  vec3 growth=texture(moss,stone.zy).rgb*w.x+texture(moss,stone.xz).rgb*w.y+texture(moss,stone.xy).rgb*w.z;
  vec4 x=texture(lichen_nra,stone.zy);
  vec4 y=texture(lichen_nra,stone.xz);
  vec4 z=texture(lichen_nra,stone.xy);
  vec4 relief=x*w.x+y*w.y+z*w.z;
  vec3 surface=mix(mineral,growth,smoothstep(.33,.81,grain.b+.25*wn.y));
  projected=wear*(.91-.41*smoothstep(.38,.94,abs(wn.y)));
  base=mix(base,surface*vec3(.96,.99,1.04),projected);
  arm.rg=mix(arm.rg,relief.ab,projected);
  cover=mix(cover,growth,projected);
  vec3 slope=(vec3(0.,x.g-.5,x.r-.5)*w.x+vec3(y.r-.5,0.,y.g-.5)*w.y+vec3(z.r-.5,z.g-.5,0.)*w.z)*2.;
  slope-=wn*dot(slope,wn);
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*slope*projected*.95);
  base*=1.+wear*(.084*bedding+.21*(grain.y-.5)-.57*fracture);
  arm.r*=1.-fracture*.47*wear;
  amount=clamp(amount+(grain.z-.35)*.53*wear+.12*fracture,0.,1.);
  base=mix(base,vec3(.083,.055,.024),wear*(1.-contact)*.78);
  vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
  NORMAL=normalize(mix(NORMAL,face*sign(dot(face,NORMAL)),.19*wear));
 }
 ALBEDO=mix(max(base,vec3(.034,.036,.032)),cover,amount)*mix(.88,1.09,seed)*contact*(1.-wet*.36);
 NORMAL_MAP=texture(normal_tex,st).rgb;
 NORMAL_MAP_DEPTH=.86*(1.-.88*projected);
 ROUGHNESS=clamp(mix(arm.g,extra.b,amount)-.37*wet,.22,.96);
 AO=clamp(mix(arm.r,extra.a,amount)*contact,.45,1.);
 SPECULAR=.21+.16*wet;
}
