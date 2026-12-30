shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform sampler2D depth_map: hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_map: hint_screen_texture, filter_linear, repeat_disable;
varying vec3 wp;
float hash(vec2 p){ vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1099,.1137)); a+=dot(a,a.yzx+31.31);return fract((a.x+a.y)*a.z); }
float noise(vec2 v){
 vec2 i=floor(v),r=fract(v);r=r*r*(3.-2.*r);
 return mix(mix(hash(i),hash(i+vec2(1,0)),r.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),r.x),r.y);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz+vec2(2462.5,1304.69);
 float f=noise(p*.33+TIME*.033);
 float w=noise(p*vec2(1.6,6.4)+TIME*vec2(-.45,.31)+f*3.);
 float r=noise(p*vec2(3.6,12.1)+TIME*vec2(.21,-.87)+f*2.);
 vec2 rip=vec2(w-.5,r-.5)*.104+vec2(f-.5,w-.5)*.049;
 vec3 n=normalize(mat3(VIEW_MATRIX)*vec3(rip.x,1.,rip.y));
 float z=texture(depth_map,SCREEN_UV).x;
 vec4 q=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 float depth=clamp(VERTEX.z-q.z/max(q.w,.00001),0.,15.);
 float fresnel=pow(1.-clamp(dot(n,VIEW),0.,1.),3.5);
 float deep=1.-exp(-depth*.84);
 vec3 bed=texture(screen_map,SCREEN_UV+rip*.048*smoothstep(.0,1.8,depth)).rgb;
 vec3 dye=mix(vec3(.062,.157,.112),vec3(.009,.064,.078),deep);
 vec3 lake=mix(bed*vec3(.75,.92,.78),dye,deep*.91);
 vec2 look_dir=normalize((mat3(INV_VIEW_MATRIX)*VIEW).xz+vec2(.001));
 vec2 mirrored=p-look_dir*(8.+14.*fresnel)+rip*8.;
 float reflection=noise(mirrored*vec2(.17,.06)+f*.2);
 float edge_mask=smoothstep(.54,1.,length(mirrored/vec2(31.,24.))+.12*reflection);
 vec3 sky=mix(vec3(.095,.205,.234),vec3(.31,.43,.50),w*.58+f*.42);
 sky=mix(sky,vec3(.032,.085,.057),edge_mask*smoothstep(.15,.84,reflection));
 float edge=1.-smoothstep(.06,.38,depth);
 vec3 result=mix(lake,sky,.13+.70*fresnel);
 result+=edge*smoothstep(.54,.86,r*.66+w*.34)*vec3(.18,.20,.15);
 ALBEDO=dye*.15;
 EMISSION=result*.81;
 NORMAL=n;
 ROUGHNESS=.19+w*.18;
 SPECULAR=.145;
 ALPHA=smoothstep(.0,.11,depth)*.97;
}
