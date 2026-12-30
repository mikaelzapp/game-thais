shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D atlas:source_color,filter_linear_mipmap,repeat_disable;
uniform bool batched=false;
uniform bool enabled=true;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 vec3 eye=INV_VIEW_MATRIX[3].xyz;
 vec3 dir=normalize(vec3(eye.x-p.x,0.,eye.z-p.z)+vec3(.0001,0.,0.));
 vec3 side=vec3(dir.z,0.,-dir.x);
 vec2 point=VERTEX.xy;
 if(batched){
  UV=INSTANCE_CUSTOM.xy+UV/9.;
  point+=INSTANCE_CUSTOM.zw;
 }
 vec3 w=(side*point.x+vec3(0.,point.y,0.))*length(MODEL_MATRIX[1].xyz);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p+w,1.);
}
void fragment(){
 if(!enabled){discard;}
 vec4 c=texture(atlas,UV);
 ALBEDO=c.rgb*.85;
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=.35;
}