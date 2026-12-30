shader_type spatial;
render_mode cull_disabled,diffuse_burley;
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
 VERTEX.xz+=vec2(.89,.43)*gust*branch;
 float age=sin(dot(MODEL_MATRIX[3].xz,vec2(.52,.19)));
 tone=vec3(1.+.13*age,1.+.05*age,1.-.11*age)*mix(.68,1.06,smoothstep(.12,5.,VERTEX.y));
}
void fragment(){
 if(!enabled){discard;}
 vec4 c=texture(atlas,UV);
 float y=dot(c.rgb,vec3(.26,.65,.09));
 float branch=birch && ((UV.x<.50)==(UV.y<.50))?1.:0.;
 vec3 leaf=mix(c.rgb,y*vec3(.65,1.16,.39),amber?.16:.38);
 ALBEDO=mix(leaf*tone*gain,c.rgb,branch);
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=mix(cut,cut*.60,smoothstep(16.,100.,length(VERTEX)));
 vec3 n=FRONT_FACING?NORMAL:-NORMAL;
 NORMAL=normalize(mix(n,VIEW_MATRIX[1].xyz,(1.-branch)*.61));
 BACKLIGHT=ALBEDO*.23*(1.-branch);
 ROUGHNESS=.86;
 SPECULAR=.16;
}