shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 palette : source_color = vec4(.42,.52,.27,1.0);
varying float blade_height;
varying float variation;
varying vec3 support_normal;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    blade_height=clamp(VERTEX.y/.04,0.0,1.0);
    float gust=sin(TIME*1.8+root.x*.42+root.z*.36+INSTANCE_CUSTOM.r*6.283);
    VERTEX.x+=gust*.0007*blade_height*blade_height;
    VERTEX.z+=cos(TIME*1.2+root.z*.31)*.0005*blade_height;
    variation=INSTANCE_CUSTOM.g;
    support_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 green=palette.rgb*mix(vec3(.54,.62,.37),vec3(1.01,1.07,.82),blade_height);
    green*=mix(.90,1.10,variation);
    ALBEDO=green;
    NORMAL=normalize(mat3(VIEW_MATRIX)*support_normal);
    ROUGHNESS=.93;
    SPECULAR=.12;
    BACKLIGHT=green*.23;
    AO=mix(.66,1.0,blade_height);
}
