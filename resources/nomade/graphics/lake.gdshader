shader_type spatial;
render_mode cull_disabled,depth_draw_never,specular_schlick_ggx;
#include "res://resources/nomade/graphics/field.gdshaderinc"
uniform sampler2D depth_tex:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D opaque_tex:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D waves18:filter_linear_mipmap,repeat_enable;
uniform sampler2D reflection18:filter_linear,repeat_disable;
uniform mat4 mirror_clip;
uniform float reflected=0.;
uniform vec3 sky18:source_color=vec3(.59,.73,.84);
uniform vec3 sun18=vec3(.41,.52,.5);
uniform float radiance18=1.;
uniform vec3 ripple18=vec3(0.,0.,-1.);
varying vec3 pos;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float e=sin(dot(pos.xz,vec2(.51,.78))+TIME*.81)+.45*sin(dot(pos.xz,vec2(-.77,1.44))+TIME*1.7);
 float lift=e*.011*wind18;
 VERTEX.y+=lift;
 pos.y+=lift;
}
float depth_at(vec2 uv,mat4 inverse_projection){
 vec4 p=inverse_projection*vec4(uv*2.-1.,textureLod(depth_tex,uv,0.).r,1.);
 return max(0.,-p.z/max(.00001,p.w));
}
void fragment(){
 vec2 p=pos.xz-origin18;
 float t=TIME;
 vec2 a=texture(waves18,p*vec2(.032,.094)+t*vec2(.005,-.009)).rg-.5;
 vec2 b=texture(waves18,p*vec2(.121,.19)+t*vec2(-.008,.013)+a*.045).ba-.5;
 vec2 ripple=(a*.19+b*.095)*wind18;
 float radius=distance(p,ripple18.xy);
 float wave=radius-ripple18.z*1.65;
 if(ripple18.z>=0. && ripple18.z<2.5){
  ripple+=normalize(p-ripple18.xy+.001)*sin(wave*21.)*.13*exp(-wave*wave*3.)*(1.-ripple18.z*.4);
 }
 vec3 nw=normalize(vec3(ripple.x,1.,ripple.y));
 vec3 n=normalize(mat3(VIEW_MATRIX)*nw);
 float gap=max(0.,depth_at(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z);
 vec2 delta=n.xy-(mat3(VIEW_MATRIX)*vec3(0.,1.,0.)).xy;
 vec2 uv=SCREEN_UV+delta*.062*smoothstep(.0,.84,gap);
 if(depth_at(uv,INV_PROJECTION_MATRIX)+VERTEX.z<.03)uv=SCREEN_UV;
 vec3 bed=textureLod(opaque_tex,uv,0.).rgb;
 float depth=clamp(gap*max(.25,abs(dot(n,VIEW))),0.,14.);
 float turbidity=texture(noise18,p*.022).r;
 float sun=max(.0,sun18.y)*radiance18;
 vec3 trans=exp(-depth*vec3(1.04,.47,.38)*(.98+.8*turbidity));
 vec3 scatter=mix(vec3(.009,.078,.085),vec3(.093,.167,.096),turbidity*turbidity)*(.21+sun);
 float shallow=exp(-depth*.96)*smoothstep(0.,.28,gap);
 if(tier18>0){
  // Reconstruct the refracted opaque receiver. Keep the pattern locked to the bed.
  vec4 receiver=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,textureLod(depth_tex,uv,0.).r,1.);
  vec3 world_bed=(INV_VIEW_MATRIX*vec4(receiver.xyz/max(.000001,receiver.w),1.)).xyz;
  vec2 ground=world_bed.xz-origin18+sun18.xz*max(.0,pos.y-world_bed.y)*.63+ripple*.56;
  vec2 c=texture(waves18,ground*.087+vec2(.012,-.016)*t).ba-.5;
  vec2 d=texture(waves18,ground*.101+vec2(.003,.012)*t+c*.048).rg-.5;
  float beam=pow(clamp(1.-length(c-d)*2.15,0.,1.),5.);
  if(tier18>=3){
   float cross_beam=pow(max(0.,1.-abs(c.x+d.y-.085)*9.),3.);
   beam+=.26*cross_beam;
  }
  bed+=sun*shallow*beam*vec3(.29,.39,.25)*(tier18==1?.62:1.);
 }
 vec3 water=bed*trans*vec3(.58,.79,.73)+scatter*(1.-trans);
 float fresnel=.031+.72*pow(1.-clamp(dot(n,VIEW),0.,1.),4.);
 vec3 refl=mix(scatter,sky18*(.18+sun*.68),.63);
 if(reflected>.01){
  vec4 clip=mirror_clip*vec4(pos,1.);
  vec2 coord=vec2(.5)+clip.xy*vec2(.5,-.5)/max(clip.w,.0001);
  coord+=delta*.11;
  vec2 border=min(coord,1.-coord);
  float fade=smoothstep(.0,.056,min(border.x,border.y))*step(.01,clip.w);
  vec3 scene=texture(reflection18,coord).rgb;
  refl=mix(refl,scene*vec3(.73,.86,.9),fade*reflected);
 }
 float foam=(1.-smoothstep(.015,.33,depth))*smoothstep(.38,.75,texture(noise18,p*.38+ripple*.34).g);
 vec3 result=mix(water,refl,fresnel);
 result=mix(result,vec3(.68,.77,.69)*(.1+sun),foam*.29);
 ALBEDO=scatter*.19;
 EMISSION=result;
 NORMAL=n;
 ROUGHNESS=clamp(.14+length(b)*.25+.32*foam,.1,.75);
 SPECULAR=.29;
 ALPHA=smoothstep(.0,.085,gap)*.98;
}
