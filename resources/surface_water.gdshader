shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
uniform sampler2D water_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 deep_tint : source_color = vec4(.09,.29,.36,1.0);
uniform vec4 shallow_tint : source_color = vec4(.33,.56,.53,1.0);
uniform vec4 sky_tint : source_color = vec4(.77,.85,.86,1.0);
uniform float kind = 0.0; // 0: fresh water, 1: lava, 2: waterfall, 3: ocean
varying vec3 pos_world;
void vertex(){pos_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 p=pos_world.xz;
    if(kind>.5 && kind<1.5){
        vec3 a=texture(water_tex,p/5.0+vec2(TIME*.012,-TIME*.008)).rgb;
        vec3 b=texture(water_tex,p/2.7-vec2(TIME*.016,TIME*.01)).rgb;
        vec3 hot=mix(a,b,.44);
        ALBEDO=hot*.75; EMISSION=hot*1.25; ROUGHNESS=.77; ALPHA=1.0;
    }else if(kind>1.5 && kind<2.5){
        vec2 uv=vec2((pos_world.x+pos_world.z)*.24,pos_world.y*.43+TIME*.95);
        float streak=texture(water_tex,uv).g;
        float thread=sin(uv.x*23.0+sin(uv.y*2.7)*.48)*.5+.5;
        vec3 col=mix(shallow_tint.rgb,vec3(.83,.91,.92),clamp(streak*.8+thread*.28,.0,1.0));
        ALBEDO=col; ROUGHNESS=.38; SPECULAR=.5; ALPHA=.79;
    }else{
        // Forward+ reverse-Z depth reconstruction. Only opaque terrain is sampled.
        float depth_raw=textureLod(depth_tex,SCREEN_UV,0.0).r;
        vec3 ndc=vec3(SCREEN_UV*2.0-1.0,depth_raw);
        #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
            ndc.z=depth_raw*2.0-1.0;
        #endif
        vec4 view=INV_PROJECTION_MATRIX*vec4(ndc,1.0);
        vec3 behind=view.xyz/max(view.w,.000001);
        vec3 behind_world=(INV_VIEW_MATRIX*vec4(behind,1.0)).xyz;
        float water_depth=max(pos_world.y-behind_world.y,0.0);
        if(depth_raw<.0000001 || CAMERA_POSITION_WORLD.y<pos_world.y) {water_depth=100.0;}
        bool ocean=kind>2.5;
        float dist=length(VERTEX);
        float fine=1.0-smoothstep(180.0,1000.0,dist);
        float phase1=dot(p,vec2(.39,.21))+TIME*.72;
        float phase2=dot(p,vec2(-.19,.63))-TIME*.87;
        float phase3=dot(p,vec2(.91,-.68))+TIME*1.33;
        float amplitude=ocean?.14:.065;
        vec2 gradient=vec2(.39,.21)*cos(phase1)*.55+vec2(-.19,.63)*cos(phase2)*.3+vec2(.91,-.68)*cos(phase3)*.12*fine;
        vec3 wn=normalize(vec3(-gradient.x*amplitude,1.0,-gradient.y*amplitude));
        if(!FRONT_FACING){wn=-wn;}
        NORMAL=normalize(mat3(VIEW_MATRIX)*wn);
        float fresnel=pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),4.0);
        float deep=1.0-exp(-water_depth*(ocean?.11:.36));
        vec3 col=mix(shallow_tint.rgb,deep_tint.rgb,deep);
        if(!ocean){col=mix(col,shallow_tint.rgb,.22);}
        float ripple=texture(water_tex,p/(ocean?18.0:5.5)+vec2(TIME*.015,-TIME*.009)).g;
        col*=.94+.13*ripple;
        float band=(1.0-smoothstep(.16,1.45,water_depth))*smoothstep(.025,.12,water_depth);
        float foam=band*smoothstep(.44,.77,ripple+.13*sin(phase1+phase2))*fine;
        col=mix(col,vec3(.72,.82,.80),foam*.72);
        ALBEDO=mix(col,sky_tint.rgb,fresnel*.28);
        ROUGHNESS=mix(.24,.39,foam);
        SPECULAR=.56;
        ALPHA=clamp(mix(ocean?.63:.55,.97,deep)+fresnel*.19+foam*.15,0.0,.99);
    }
}
