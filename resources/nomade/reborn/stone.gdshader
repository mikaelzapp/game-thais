shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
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
 height=VERTEX.y*length(MODEL_MATRIX[1].xyz);
 seed=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(1.47,4.33)))*113.);
}
void fragment(){
 vec2 q=wp.xz*.73+wp.y*vec2(.17,.14);
 vec4 m=texture(moss,q);
 vec4 l=texture(lichen,q*.61);
 vec3 base=texture(albedo_tex,UV).rgb;
 vec3 arm=texture(arm_tex,UV).rgb;
 float wet=(1.-smoothstep(25.18,25.72,wp.y))*(1.-smoothstep(31.,42.,distance(wp.xz,vec2(-2462.5,-1304.69))));
 float ratio=smoothstep(.24,.77,seed);
 float amount=smoothstep(.65,1.15,wn.y*.55+mix(l.a,m.a,ratio)*.65+seed*.3)*.86;
 vec4 extra=mix(texture(lichen_nra,q*.61),texture(moss_nra,q),ratio);
 vec3 cover=mix(l.rgb,m.rgb,ratio);
 float contact=mix(.73,1.,smoothstep(.0,.56,height));
 ALBEDO=mix(max(base,vec3(.034,.036,.032)),cover,amount)*mix(.88,1.09,seed)*contact*(1.-wet*.36);
 NORMAL_MAP=texture(normal_tex,UV).rgb;
 NORMAL_MAP_DEPTH=.86;
 ROUGHNESS=clamp(mix(arm.g,extra.b,amount)-.37*wet,.22,.96);
 AO=clamp(mix(arm.r,extra.a,amount)*contact,.45,1.);
 SPECULAR=.21+.16*wet;
}
