shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_relief=false;
uniform bool root=false;
uniform float graft=0.;
uniform float gain=1.0;
varying vec3 wp;
varying vec3 wn;
varying float ht;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 ht=wp.y-MODEL_MATRIX[3].y;
}
void fragment(){
 if((CAMERA_VISIBLE_LAYERS & 262144u)==0u && wp.y<25.26)discard;
 vec3 n=normalize(NORMAL);
 vec2 uv=UV;
 vec3 c=texture(bark,uv).rgb*gain;
 vec2 patch=wp.xz*.28+wp.y*vec2(.18,.13);
 vec3 m=texture(moss,patch).rgb;
 float noise=texture(moss,patch*.35).g;
 vec2 at=vec2(wp.x*.63+wp.z*.41,wp.y*.46+wp.x*.06);
 vec3 micro=texture(grain,at).rgb;
 c*=mix(vec3(1.),clamp(micro*5.2+.43,vec3(.49),vec3(1.74)),.88*(1.-smoothstep(14.,45.,length(VERTEX))));
 if(graft>0.){
  float seam=1.-smoothstep(1.,5.4,abs(ht-graft));
  vec3 tight=texture(grain,vec2(wp.x*.19-wp.z*.34,wp.y*.176)).rgb;
  c=mix(c,tight*.62+micro*.28,seam*.85);
  c*=.71+.29*smoothstep(2.5,8.,ht);
 }
 float wet=clamp(.58+wn.y*.38+noise*1.65+.17*sin(wp.x+wp.z)-.38*texture(moss,patch*2.1).r,0.,1.);
 wet*=root?.88:mix(.07,.93,1.-smoothstep(0.,4.5,ht));
 c=mix(c,m*.83,smoothstep(.49,.93,wet)*.83);
 ALBEDO=c*(root?1.08:mix(.58,1.,smoothstep(-.16,1.5,ht)));
 if(has_relief){
  vec3 a=dFdx(VERTEX),b=dFdy(VERTEX);
  vec2 x=dFdx(uv),y=dFdy(uv);
  vec3 tx=cross(b,n),ty=cross(n,a);
  vec3 t=tx*x.x+ty*y.x;
  vec3 bit=tx*x.y+ty*y.y;
  float inv=inversesqrt(max(max(dot(t,t),dot(bit,bit)),1e-14));
  vec2 d=texture(relief,uv).rg*2.-1.;
  NORMAL=normalize(n+.68*inv*(d.x*t-d.y*bit));
 }
 ROUGHNESS=.88;
 SPECULAR=.21;
}