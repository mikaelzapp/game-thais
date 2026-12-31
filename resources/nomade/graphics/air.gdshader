shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D flow:filter_linear_mipmap,repeat_enable;
uniform float emission=1.;
uniform int kind=0;
varying float age;
varying float phase;
varying vec3 pos;
void vertex(){
 age=clamp(INSTANCE_CUSTOM.y,0.,1.);
 phase=fract(float(INSTANCE_ID)*.61803398+.123);
 float angle=INSTANCE_CUSTOM.x;
 vec3 p=MODEL_MATRIX[3].xyz;
 float drift=sin(TIME*1.42+phase*39.+age*4.);
 if(kind==0)p.xz+=vec2(drift,.34*drift)*age*.48;
 if(kind==3 || kind==6)p+=vec3(drift,sin(TIME*1.7+phase*41.),sin(age*8.+phase*98.))*.41;
 if(kind==4)p.xz+=vec2(drift,.4*drift)*.51;
 if(kind==0)VERTEX.xy*=.48+1.95*age;
 if(kind==2)VERTEX.xy*=vec2(1.-age*.66,1.2-age*.34);
 if(kind==4)VERTEX.x*=.37+.64*abs(sin(TIME*2.+phase*24.));
 VERTEX.xy=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*VERTEX.xy;
 float s=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*s,0.),vec4(INV_VIEW_MATRIX[1].xyz*s,0.),vec4(INV_VIEW_MATRIX[2].xyz*s,0.),vec4(p,1.));
 pos=p;
}
void fragment(){
 vec2 u=UV*2.-1.;
 if(kind==1 && pos.y<42.98)discard;
 float r=length(u);
 float feather=1.-smoothstep(.12,.99,r);
 float pulse=.5+.5*sin(TIME*(2.+phase*1.5)+phase*176.);
 float fade=smoothstep(.0,.13,age)*(1.-smoothstep(.65,1.,age));
 vec3 c=vec3(.82,.72,.49);
 float alpha=feather*.53;
 float gain=0.;
 if(kind==0){
  vec3 n=texture(flow,UV*.27+vec2(phase,age*.26)).rgb;
  c=mix(vec3(.10,.081,.073),vec3(.37,.33,.28),age);
  alpha=feather*smoothstep(.19,.79,n.r*.68+n.b*.32)*.28;
 }else if(kind==1){
  c=vec3(1.,.24,.025);gain=5.*pulse+2.;alpha=feather;
 }else if(kind==2){
  float n=texture(flow,UV*.18+vec2(phase,TIME*.56)).r;
  c=mix(vec3(1.,.48,.026),vec3(.98,.058,.002),clamp(age+.27*(1.-UV.y),0.,1.));
  gain=2.9;n*=.85;
  alpha=1.-smoothstep(.13,.84,r+.31*(.35-n));
 }else if(kind==3){
  c=vec3(.71,1.,.145);gain=1.4+pulse*8.;
  alpha=(.06+.94*pulse)*(.19*feather+.81*(1.-smoothstep(.07,.35,r)));
 }else if(kind==4){
  float width=.61*(1.-u.y*u.y);
  c=mix(vec3(.13,.074,.012),vec3(.47,.236,.047),phase);
  alpha=(1.-smoothstep(width-.12,width,abs(u.x+.13*sin(u.y*3.))))*(1.-smoothstep(.8,1.,abs(u.y)));
 }else if(kind==5){
  c=vec3(.61,.81,.86);alpha=.77*feather;
 }else if(kind==6){
  c=vec3(.044,.032,.016);alpha=.85*feather;
 }
 ALBEDO=c*(1.+gain*emission);
 ALPHA=alpha*fade*smoothstep(.14,.57,length(VERTEX));
}