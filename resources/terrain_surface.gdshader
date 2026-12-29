shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D ground_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D accent_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D accent_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_nr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sea_level = 0.0;
uniform float airborne = 0.0;
uniform float humidity : hint_range(0.0,1.0) = 0.55;
uniform float beach_height = 14.0;
uniform float snow_line = 2400.0;
uniform float snow_strength : hint_range(0.0,1.0) = 0.0;
uniform float accent_strength : hint_range(0.0,1.0) = 0.28;
uniform float wet_strength : hint_range(0.0,1.0) = 0.65;
uniform float rock_scale = 11.0;
uniform float ground_scale = 5.0;
uniform float variation_seed = 0.0;
uniform float living_ground = 0.0;
uniform sampler2D carpet_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float carpet_strength = 0.0;
varying vec3 pos_world;
varying vec3 norm_world;
varying vec2 masks;
float hash2(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) { vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),f.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),f.x),f.y); }
void vertex() {
    pos_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    norm_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    masks = UV2;
}
void fragment() {
    vec3 n = normalize(norm_world);
    vec2 p = pos_world.xz;
    float macro_value = noise2(p/63.0+vec2(variation_seed,variation_seed*.3));
    float detail_patch = noise2(p/18.0+vec2(9.0,variation_seed))*.72 + noise2(p/4.8+vec2(variation_seed,4.0))*.28;
    float regional = noise2(p/240.0+vec2(variation_seed));
    float moisture = clamp(humidity*.65 + masks.x*.65 + macro_value*.25,0.0,1.0);
    float slope = 1.0-clamp(n.y,0.0,1.0);
    float stone = max(smoothstep(.16,.53,slope+(macro_value-.5)*.11),smoothstep(.25,.75,masks.y));
    vec2 uv = p/max(ground_scale,.1);
    vec2 uv_b = mat2(vec2(.8,.6),vec2(-.6,.8))*uv*.71+vec2(3.17,8.23);
    float patch = smoothstep(.25,.75,noise2(p/38.0+vec2(1.0,variation_seed)));
    vec3 grass = mix(texture(ground_tex,uv).rgb,texture(ground_tex,uv_b).rgb,patch*.65);
    vec3 soil = texture(soil_tex,p/max(ground_scale*.75,.1)).rgb;
    vec3 accent = texture(accent_tex,p/max(ground_scale*1.35,.1)).rgb;
    vec3 w = pow(abs(n),vec3(4.0)); w /= max(w.x+w.y+w.z,.0001);
    vec3 q = pos_world/max(rock_scale,.1);
    vec3 rock = texture(rock_tex,q.zy).rgb*w.x + texture(rock_tex,q.xz).rgb*w.y + texture(rock_tex,q.xy).rgb*w.z;
    float soil_mix = smoothstep(.46,.84,detail_patch+(1.0-moisture)*.18)*.87;
    float accent_mix = accent_strength*smoothstep(.27,.83,macro_value);
    vec3 base = mix(grass,soil,soil_mix);
    base = mix(base,accent,accent_mix);
    base = mix(base,soil,masks.x*wet_strength*.68);
    float beach = (1.0-airborne)*step(.01,beach_height)*(1.0-smoothstep(sea_level+beach_height*.32,sea_level+max(beach_height,1.0),pos_world.y))*(1.0-smoothstep(.12,.38,slope));
    base = mix(base,texture(sand_tex,p/2.7).rgb,beach);
    base = mix(base,rock,stone);
    float snow = snow_strength*smoothstep(snow_line-55.0,snow_line+90.0,pos_world.y+(macro_value-.5)*75.0)*(1.0-smoothstep(.23,.64,slope))*(1.0-masks.y);
    base = mix(base,texture(snow_tex,p/5.0).rgb,snow);
    float underwater=(1.0-airborne)*(1.0-smoothstep(sea_level-65.0,sea_level+1.0,pos_world.y));
    base = mix(base,rock*vec3(.58,.74,.78),underwater*.8);
    // Fine ground-scale variation keeps the distant green from resembling flat paint.
    // The near field is covered by actual curved blade geometry, not this noise.
    float living = living_ground*(1.0-stone)*(1.0-beach)*(1.0-snow)*(1.0-underwater);
    if (living > .01 && length(VERTEX) < 110.0) {
        float fine_cover = noise2(p/.32+vec2(variation_seed))*.63+noise2(p/.09)*.37;
        base *= mix(1.0,mix(.89,1.10,fine_cover),living*.48*(1.0-smoothstep(24.0,110.0,length(VERTEX))));
    }
    // Fine directional blade pattern remains after geometry streams out. Never replaces the near MultiMesh.
    float turf = living * carpet_strength * (1.0-smoothstep(.60,.94,soil_mix));
    if (turf > .001 && length(VERTEX) < 160.0) {
        float hair = texture(carpet_detail, p/2.0).r;
        float hair2 = texture(carpet_detail, mat2(vec2(.8,.6),vec2(-.6,.8))*p/2.6+vec2(4.3,8.2)).r;
        float cover = mix(hair,hair2,patch*.58);
        // Keep a visible soil underlayer, independent of blade geometry.
        float soil_grain = noise2(p/.14)*.60 + noise2(p/.043)*.40;
        float openings = smoothstep(.55,.88,noise2(p/.83+vec2(variation_seed)))*.22;
        base = mix(base,soil,openings*turf);
        base *= mix(1.0, mix(.83,1.17,cover)*mix(.94,1.06,soil_grain), turf*(1.0-smoothstep(65.0,160.0,length(VERTEX))));
    }
    ALBEDO = base * mix(.88,1.12,macro_value) * mix(.92,1.07,regional) * (1.0-masks.x*wet_strength*.12);
    float wet_mix = masks.x*wet_strength*.68;
    float rough = clamp(mix(.92,.70,masks.x*wet_strength)-snow*.07+detail_patch*.04,.45,1.0);
    // No UV tangents are required. Project the packed normal slopes onto the actual world tangent plane.
    float near_detail = 1.0-smoothstep(85.0,230.0,length(VERTEX));
    if (near_detail > .001) {
        vec3 ng=texture(ground_nr,uv).rgb;
        vec3 ns=texture(soil_nr,p/max(ground_scale*.75,.1)).rgb;
        vec3 na=texture(accent_nr,p/max(ground_scale*1.35,.1)).rgb;
        vec3 nb=texture(sand_nr,p/2.7).rgb;
        vec3 nn=texture(snow_nr,p/5.0).rgb;
        vec3 rx=texture(rock_nr,q.zy).rgb;
        vec3 ry=texture(rock_nr,q.xz).rgb;
        vec3 rz=texture(rock_nr,q.xy).rgb;
        vec3 planar=mix(mix(mix(ng,ns,soil_mix),na,accent_mix),ns,wet_mix);
        planar=mix(planar,nb,beach);
        vec3 perturb=vec3(planar.r*2.0-1.0,0.0,planar.g*2.0-1.0);
        vec3 rp=vec3(0.0,rx.g*2.0-1.0,rx.r*2.0-1.0)*w.x + vec3(ry.r*2.0-1.0,0.0,ry.g*2.0-1.0)*w.y + vec3(rz.r*2.0-1.0,rz.g*2.0-1.0,0.0)*w.z;
        perturb=mix(perturb,rp,stone);
        perturb=mix(perturb,vec3(nn.r*2.0-1.0,0.0,nn.g*2.0-1.0),snow);
        perturb-=n*dot(perturb,n);
        NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(n+perturb*near_detail*.57));
        float rr=mix(mix(planar.b,dot(vec3(rx.b,ry.b,rz.b),w),stone),nn.b,snow);
        rough=mix(rough,rr,near_detail);
    }
    ROUGHNESS=clamp(rough-masks.x*wet_strength*.16,.23,1.0);
    SPECULAR = mix(.19,.32,wet_mix);
}
