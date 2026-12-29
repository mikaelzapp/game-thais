shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 palette : source_color = vec4(.65,.74,.42,1.0);
uniform float flower = 0.0;
uniform float wind_strength = .14;
varying float blade_height;
varying vec3 tint;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    float phase=root.x*.16+root.z*.13+INSTANCE_CUSTOM.r*6.283;
    blade_height=max(VERTEX.y,0.0);
    float gust=.65+.35*sin(TIME*.43+root.x*.025+root.z*.017);
    VERTEX.x+=sin(TIME*2.1+phase)*wind_strength*blade_height*gust;
    VERTEX.z+=cos(TIME*1.5+phase*.78)*wind_strength*blade_height*.55*gust;
    float dist=length(root-CAMERA_POSITION_WORLD);
    VERTEX.y*=1.0-smoothstep(108.0,145.0,dist);
    tint=mix(vec3(.82,.88,.75),vec3(1.15,1.11,1.02),INSTANCE_CUSTOM.g);
}
void fragment(){
    float petals=flower*smoothstep(.05,.20,COLOR.r-COLOR.g);
    // Petal colors are warmer than blades; the rest uses the island palette.
    petals=max(petals,flower*smoothstep(.85,.97,COLOR.r)*smoothstep(.18,.31,blade_height));
    ALBEDO=mix(palette.rgb*COLOR.rgb*tint,vec3(.90,.72,.32)*COLOR.rgb,petals);
    ROUGHNESS=.91;
    SPECULAR=.15;
    BACKLIGHT=ALBEDO*.18;
    AO=mix(.70,1.0,smoothstep(.01,.28,blade_height));
}
