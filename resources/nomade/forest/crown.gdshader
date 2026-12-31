shader_type spatial;
render_mode cull_disabled,diffuse_burley;
#include "res://resources/nomade/graphics/field.gdshaderinc"
uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float cut=.34;
uniform bool enabled=true;
uniform bool amber=false;
uniform bool birch=false;
uniform float gain=1.;
varying vec3 tone;
void vertex(){
 vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float branch=clamp(VERTEX.y*.35,0.,1.);
 float phase=dot(w.xz,vec2(.33,.105));
 float wave=sin(phase-TIME*1.63+.53*sin(w.z*.27+TIME*.55));
 float gust=.051*wave+.028*sin(w.y*1.1+phase-TIME*2.18);
 if(active18)gust=wind18*(.047*wave18(w.xz,TIME)+.013*sin(w.x*7.+w.z*3.+TIME*4.1)+.032*sin(.93*TIME+phase*.22+w.y*.076));
 VERTEX.xz+=vec2(.89,.43)*gust*branch;
 float age=sin(dot(MODEL_MATRIX[3].xz,vec2(.52,.19)));
 tone=vec3(1.+.13*age,1.+.05*age,1.-.11*age)*mix(.68,1.06,smoothstep(.12,5.,VERTEX.y));
}
void fragment(){
 if((CAMERA_VISIBLE_LAYERS & 262144u)==0u && (INV_VIEW_MATRIX*vec4(VERTEX,1.)).y<25.26)discard;
 if(!enabled){discard;}
 vec4 c=texture(atlas,UV);
 float y=dot(c.rgb,vec3(.26,.65,.09));
 float branch=birch && ((UV.x<.50)==(UV.y<.50))?1.:0.;
 vec3 leaf=mix(c.rgb,y*vec3(.65,1.16,.39),amber?.16:.38);
 ALBEDO=mix(leaf*tone*gain,c.rgb,branch);
 if(active18){
  float dry=smoothstep(.71,1.,sin(dot(MODEL_MATRIX[3].xz,vec2(.45,.93)))+.13*sin(UV.y*5.));
  ALBEDO=mix(ALBEDO,ALBEDO*vec3(1.35,.88,.51),dry*.65*(1.-branch));
  AO=clamp(.58+.39*tone.g+.28*y,.55,1.);
  AO_LIGHT_AFFECT=.28;
 }
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=mix(cut,cut*.60,smoothstep(16.,100.,length(VERTEX)));
 vec3 n=FRONT_FACING?NORMAL:-NORMAL;
 NORMAL=normalize(mix(n,VIEW_MATRIX[1].xyz,(1.-branch)*.61));
 if(active18 && length(VERTEX)<18.){
  vec3 response=dFdx(y)*normalize(dFdx(VERTEX)+.00001)+dFdy(y)*normalize(dFdy(VERTEX)+.00001);
  NORMAL=normalize(NORMAL-response*.43*(1.-branch));
 }
 BACKLIGHT=ALBEDO*(active18?.47:.23)*(1.-branch);
 ROUGHNESS=active18?clamp(.89-y*.27,.57,.92):.86;
 SPECULAR=.16;
}