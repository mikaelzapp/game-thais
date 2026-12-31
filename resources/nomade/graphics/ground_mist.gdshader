shader_type fog;
uniform sampler2D veil:filter_linear_mipmap,repeat_enable;
uniform float weight=.035;
uniform float breeze=1.;
uniform vec3 tint:source_color=vec3(.80,.87,.90);
void fog(){
 vec3 q=UVW-.5;
 vec2 dir=vec2(.022,.009)*TIME*breeze;
 float broad=textureLod(veil,WORLD_POSITION.xz*.011-dir*.16,1.).r;
 float wisps=textureLod(veil,WORLD_POSITION.xz*.027-dir*.38+vec2(.02*WORLD_POSITION.y,broad*.04),2.).b;
 float envelope=max(0.,1.-dot(q,q)*4.);
 DENSITY=weight*envelope*envelope*smoothstep(.15,.89,broad*.69+wisps*.31);
 ALBEDO=tint;
}