shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://resources/nomade/graphics/field.gdshaderinc"
uniform float grass18=1.;
uniform vec3 actor18=vec3(0.,-1000.,0.);
uniform sampler2D blade_atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D zones : filter_linear_mipmap, repeat_disable;
uniform float reach=119.0;
uniform float long_grass=1.0;
uniform float short_grass=1.0;
varying vec3 pigment;
varying float along;
varying float sunlight;
void vertex(){
 vec3 origin=MODEL_MATRIX[3].xyz;
 vec3 local=VERTEX;
 vec2 pivot=(mat3(MODEL_MATRIX)*vec3(UV2.x,0.,UV2.y)).xz;
 vec2 p=origin.xz+pivot;
 vec4 env=textureLod(zones,field_uv(origin.xz),0.);
 float patch=INSTANCE_CUSTOM.z;
 float r=INSTANCE_CUSTOM.w;
 float blade=COLOR.g;
 along=COLOR.r;
 float tall=COLOR.b;
 float t=along*along;
 float phase=dot(p,vec2(.27,.16));
 float wave=sin(phase-TIME*1.63+.53*sin(p.y*.27+TIME*.55));
 float gust=.51+.30*wave+.16*sin(p.x*.48-p.y*.21-TIME*2.18);
 float height=mix((.062+.126*r+.059*patch)*short_grass,(.155+1.425*patch)*(.62+.38*r)*long_grass,tall);
 height*=mix(.38,1.,smoothstep(.0,.19,r))*mix(.69,1.0,blade);
 float dist=length(origin-CAMERA_POSITION_WORLD);
 height*=1.-smoothstep(reach*.79,reach,dist);
 float stress=0.;
 float dark=0.;
 if(active18){
  vec2 uv18=field_uv(p);
  vec4 f=textureLod(crowns18,uv18,0.);
  vec4 land=textureLod(land18,uv18,0.);
  float n=textureLod(noise18,p/20.,1.).g;
  float pine=needle18(f,n);
  dark=f.b;
  stress=clamp(.82*pine+.34*f.g+.27*land.b-.22*land.r,0.,1.);
  float density=grass18*(1.-smoothstep(.06,.92,pine))*(1.-.62*f.g);
  float rank=fract(blade*.741+r*.81+patch*.37);
  float keep=smoothstep(rank-.09,rank+.08,density);
  if(f.a>.16 || land.a>.04 || pine>.86 || density<.001)keep=0.;
  height*=keep*(1.-.63*stress)*(.93+.23*n);
  gust=gust*wind18;
 }
 float seed=(1.-COLOR.a)*smoothstep(.37,.89,patch);
 float s=height*local.y;
 vec2 dir=normalize(vec2(.9,.43)+.24*vec2(wave,sin(phase)));
 vec2 bend=dir*(.050+.21*gust+.035*sin(TIME*3.7+phase*4.+blade*5.))*height*t;
 if(active18){
  vec2 push=p-actor18.xz;
  float press=(1.-smoothstep(.16,.88,length(push)))*(1.-smoothstep(.9,1.9,abs(origin.y-actor18.y)));
  bend+=normalize(push+.0001)*press*t*height*.63;
  s*=1.-press*.47;
 }
 vec3 w=mat3(MODEL_MATRIX)*vec3(local.x,0.,local.z);
 w.xz=pivot+(w.xz-pivot)*(.68+height*.45+blade*.26)+bend;
 w.y=s+dot(pivot,INSTANCE_CUSTOM.xy)-.012*(1.-along);
 if(active18 && height<.001)w.y-=2.;
 VERTEX=transpose(mat3(MODEL_MATRIX))*w;
 // Tilt light capture progressively away from the roots.
 vec3 up=normalize(vec3(-INSTANCE_CUSTOM.x,1.,-INSTANCE_CUSTOM.y)+vec3(w.x-pivot.x,0.,w.z-pivot.y)*1.7);
 NORMAL=transpose(mat3(MODEL_MATRIX))*up;
 float amber=smoothstep(.57,1.03,.39*patch+.21*r+.37*blade+.14*sin(p.x*.23+p.y*.31));
 vec3 cool=vec3(.059,.123,.026);
 vec3 tip=mix(vec3(.195,.326,.069),vec3(.558,.396,.123),amber);
 tip=mix(tip,vec3(.10,.238,.079),env.g*.86);
 vec3 base=mix(cool*.31,cool,.22+r*.55);
 pigment=mix(base,tip,smoothstep(.02,.95,along))*(.76+.32*r+.21*blade);
 pigment=mix(pigment,vec3(.65,.49,.192),seed*smoothstep(.78,.86,along)*(.60+.38*r));
 pigment*=1.-.46*env.g-.32*env.a;
 if(active18){
  pigment=mix(pigment,pigment*vec3(1.37,.89,.49),stress);
  pigment*=1.-.31*dark;
 }
 sunlight=(.25+.75*along)*(1.-.23*dark);
}
void fragment(){
 if((CAMERA_VISIBLE_LAYERS & 262144u)==0u && (INV_VIEW_MATRIX*vec4(VERTEX,1.)).y<25.26)discard;
 vec3 tex=texture(blade_atlas,vec2(.17+.018*UV.x,.84-.62*UV.y)).rgb;
 float rib=1.-smoothstep(.0,.21,abs(UV.x));
 float veins=sin(18.*UV.x+UV.y*3.1)*.036+rib*.16;
 ALBEDO=pigment*(.85+.42*tex+veins*(1.-smoothstep(1.,6.,length(VERTEX))));
 ROUGHNESS=.84;
 AO=sunlight;
 AO_LIGHT_AFFECT=.42;
 BACKLIGHT=ALBEDO*(.11+.28*along);
}
