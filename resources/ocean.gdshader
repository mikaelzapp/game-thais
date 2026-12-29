shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
void fragment() {
    vec2 p = UV * 1450.0;
    float w = sin(p.x*1.4 + p.y*0.6 + TIME*0.8) * cos(p.y*1.1-p.x*0.4+TIME*0.65);
    ALBEDO = mix(vec3(0.09,0.25,0.34),vec3(0.17,0.38,0.43),w*0.5+0.5);
    ROUGHNESS = 0.34;
    ALPHA = 0.84;
}
