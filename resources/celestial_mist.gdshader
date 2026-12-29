shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Lightweight distant wisps. No changes to island geometry; no volumetric fog simulation.
uniform sampler2D cloud_field : filter_linear_mipmap, repeat_enable;
uniform vec4 mist_color : source_color = vec4(.82,.88,.90,1.0);
uniform float opacity = .48;
uniform float phase = 0.0;
varying vec3 wpos;
void vertex(){wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 p=UV*2.0-1.0;
    float edge=1.0-smoothstep(.30,1.0,length(p));
    vec2 u=UV*2.1+vec2(phase,TIME*.0018);
    float n=texture(cloud_field,u).r*.75+texture(cloud_field,u*2.4+vec2(.37,.13)).r*.25;
    float density=smoothstep(.42,.65,n)*edge;
    float fade=smoothstep(120.0,350.0,distance(CAMERA_POSITION_WORLD,wpos));
    ALBEDO=mist_color.rgb;
    ALPHA=density*opacity*fade;
}
