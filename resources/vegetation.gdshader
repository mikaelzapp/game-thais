shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float wind_strength = .1;
uniform float material_roughness = .9;
uniform float foliage = 1.0;
varying vec3 variation;
varying float plant_height;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    float phase=root.x*.091+root.z*.067;
    plant_height=max(VERTEX.y,0.0);
    float top=min(plant_height,2.8);
    float gust=.65+.35*sin(TIME*.37+root.x*.016+root.z*.013);
    VERTEX.x+=sin(TIME*1.9+phase)*wind_strength*top*gust;
    VERTEX.z+=cos(TIME*1.3+phase*.83)*wind_strength*top*.45*gust;
    variation=vec3(.95+sin(phase)*.055,.99+cos(phase*.71)*.055,.96+sin(phase*.42)*.045);
}
void fragment(){
    // RGB mesh colors are already linear. Restrict leaf transmission to green surfaces.
    float leaf=foliage*smoothstep(-.01,.10,COLOR.g-max(COLOR.r,COLOR.b));
    float base_ao=mix(.78,1.0,smoothstep(.0,.72,plant_height));
    ALBEDO=COLOR.rgb*variation*base_ao;
    ROUGHNESS=material_roughness;
    SPECULAR=.19;
    BACKLIGHT=ALBEDO*leaf*.26;
    AO=mix(.77,1.0,smoothstep(.0,.70,plant_height));
}
