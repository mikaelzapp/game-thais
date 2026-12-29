shader_type sky;
// No TIME/POSITION: the radiance cubemap need only update when the preset changes.
uniform sampler2D cloud_field : filter_linear_mipmap, repeat_enable;
uniform vec4 zenith : source_color = vec4(.28,.47,.65,1.0);
uniform vec4 horizon : source_color = vec4(.77,.85,.86,1.0);
uniform vec4 cloud_light : source_color = vec4(1.0,.95,.84,1.0);
uniform vec4 cloud_shadow : source_color = vec4(.60,.68,.75,1.0);
uniform vec4 sun_tint : source_color = vec4(1.0,.89,.7,1.0);
uniform vec3 sun_dir = vec3(.6,.5,.6);
uniform float coverage = .53;
void sky(){
    vec3 d = normalize(EYEDIR);
    float elev = max(d.y,0.0);
    float up = pow(elev,.55);
    vec3 c = mix(horizon.rgb,zenith.rgb,up);
    c = mix(horizon.rgb*.78,c,smoothstep(-.22,.02,d.y));
    float s = max(dot(d,normalize(sun_dir)),0.0);
    c += sun_tint.rgb*(pow(s,12.0)*.085+pow(s,160.0)*.24);
    float disc = smoothstep(.99990,.99997,s);
    c += sun_tint.rgb*disc*5.0;
    if(d.y>.025){
        vec2 uv = d.xz/(d.y+.22)*.19 + vec2(.37,.14);
        float f = texture(cloud_field,uv).r*.72 + texture(cloud_field,uv*2.6+vec2(.19,.52)).r*.28;
        float cloud = smoothstep(coverage-.055,coverage+.12,f)*smoothstep(.025,.16,d.y);
        float light_edge = texture(cloud_field,uv-normalize(sun_dir).xz*.022).r;
        float lit = clamp(.48+(f-light_edge)*4.5 + (1.0-f)*.25,0.0,1.0);
        vec3 cloud_col = mix(cloud_shadow.rgb,cloud_light.rgb,lit);
        cloud_col = mix(horizon.rgb,cloud_col,smoothstep(.025,.22,d.y));
        c = mix(c,cloud_col,cloud*.92);
    }
    COLOR = c;
}
