shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D ao_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 tint : source_color = vec4(1);
uniform vec4 rough_channel = vec4(1,0,0,0);
uniform vec4 ao_channel = vec4(1,0,0,0);
uniform float roughness_value = 1.0;
uniform float normal_strength = 1.0;
uniform float alpha_cut = .42;
uniform float plant_height = .25;
uniform float wind_strength = .014;
uniform bool has_normal = false;
uniform bool canopy = false;
uniform bool grass = false;
uniform bool show_foliage = true;
varying float tip;
varying float variation;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float phase=dot(root.xz,vec2(.24,.19));
 tip=clamp(VERTEX.y/max(plant_height,.001),0.0,1.0);
 float gust=.65+.35*sin(TIME*.51+phase*.37);
 float bend=tip*tip*wind_strength*gust;
 VERTEX.x+=sin(TIME*1.3+phase+VERTEX.y*.5)*bend;
 VERTEX.z+=cos(TIME*.9+phase*.73)*bend*.52;
 variation=.95+.05*sin(phase*1.51);
}
void fragment(){
 if(!show_foliage){discard;}
 vec4 c=texture(color_map,UV)*tint;
 ALBEDO=c.rgb*variation*mix(.74,1.02,smoothstep(0.0,.8,tip));
 if(canopy){
  // Preserve the needle texture while cooling the warm atlas under direct sun.
  float luma=dot(ALBEDO,vec3(.27,.62,.11));
  ALBEDO=mix(ALBEDO,luma*vec3(.58,1.19,.58),.52)*1.14;
 }
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=alpha_cut*mix(1.0,canopy ? .66 : .82,smoothstep(4.0,60.0,length(VERTEX)));
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 if(grass){
  // Bend shading normals toward the sky to hide seams between crossing blades.
  NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,.74));
  float lightness=dot(c.rgb,vec3(.24,.65,.11));
  vec3 green=mix(vec3(.067,.097,.026),vec3(.29,.36,.077),smoothstep(.0,1.,tip));
  ALBEDO=mix(c.rgb*1.36,green*(.78+lightness*1.4),.68)*variation;
 }
 ROUGHNESS=clamp(roughness_value*dot(texture(rough_map,UV),rough_channel),.38,1.0);
 AO=clamp(dot(texture(ao_map,UV),ao_channel),.48,1.0);
 AO_LIGHT_AFFECT=.30;
 if(has_normal){NORMAL_MAP=texture(normal_map,UV).rgb;NORMAL_MAP_DEPTH=normal_strength*(grass ? .27 : .76);}
 BACKLIGHT=ALBEDO*.24;
 SPECULAR=.18;
}
