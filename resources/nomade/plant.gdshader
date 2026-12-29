shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D foliage_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bark_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_nra : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float show_foliage=1.0;
uniform float wind=1.0;
uniform bool ambientcg_pbr=false;
varying float part;
varying float h;
varying vec3 lp;
varying vec3 local_n;
varying vec3 variation;
void vertex(){
 part=UV2.x;h=max(VERTEX.y,0.0);lp=VERTEX;local_n=NORMAL;vec3 root=MODEL_MATRIX[3].xyz;
 float phase=root.x*.14+root.z*.12;float gust=.62+.38*sin(TIME*.48+root.x*.025+root.z*.022);
 float bend=part>.5&&part<1.5?min(h*.009,.075):(part>1.5&&part<2.5?h*.16*UV.y*UV.y:0.0);
 VERTEX.x+=sin(TIME*1.65+phase+lp.y*.83)*bend*gust*wind;
 VERTEX.z+=cos(TIME*1.2+phase*.68+lp.z)*bend*.54*gust*wind;
 variation=vec3(.94+sin(phase)*.07,.98+cos(phase*.77)*.07,.95+sin(phase*.43)*.06);
}
// Packed normals use +V as the second tangent direction. Reconstruct the
// cylindrical UV tangent frame in view space without changing geometry.
vec3 bark_normal(vec3 n, vec3 view_pos, vec2 uv, vec2 xy){
 vec3 p1=dFdx(view_pos),p2=dFdy(view_pos);vec2 u1=dFdx(uv),u2=dFdy(uv);
 float det=u1.x*u2.y-u1.y*u2.x;
 if(abs(det)<0.000001){return n;}
 vec3 t=(p1*u2.y-p2*u1.y)/det;
 vec3 b=(p2*u1.x-p1*u2.x)/det;
 t-=n*dot(n,t);b-=n*dot(n,b);
 if(length(t)<0.00001||length(b)<0.00001){return n;}
 return normalize(n+normalize(t)*xy.x*.65+normalize(b)*xy.y*.65);
}
void fragment(){
 vec3 rgb=COLOR.rgb;float rough=.92;float ao=1.0;float back=0.0;float alpha=1.0;
 if(part<.5){vec2 uv=vec2(atan(lp.z,lp.x)/6.283*2.0,lp.y/.78);vec4 nr=texture(bark_nra,uv);vec3 bark_rgb=texture(bark_color,uv).rgb;rgb=ambientcg_pbr?bark_rgb*mix(vec3(.75),vec3(1.08),clamp(rgb,vec3(0),vec3(1))):rgb*bark_rgb;rgb=mix(rgb,rgb*vec3(.74,1.15,.67),1.0-smoothstep(.1,.65,h));rough=nr.b;ao=nr.a;NORMAL=ambientcg_pbr?bark_normal(normalize(NORMAL),VERTEX,uv,nr.rg*2.0-1.0):normalize(NORMAL+vec3(nr.rg*2.0-1.0,0)*.26);}
 else if(part<1.5){vec4 leaf=texture(foliage_tex,UV);alpha=leaf.a*show_foliage;rgb*=leaf.rgb;back=.37;ao=.83;rough=.84;}
 else if(part<2.5){float tip=UV.y;rgb*=mix(vec3(.47,.55,.27),vec3(.84,.95,.57),tip);back=.31;ao=mix(.60,1.0,tip);}
 else if(part<3.5){rgb*=.76;rough=.97;ao=.86;}
 else{vec3 n=normalize(NORMAL);vec3 projection_n=ambientcg_pbr?normalize(local_n):n;vec3 w=pow(abs(projection_n),vec3(3.0));w/=max(dot(w,vec3(1.0)),.001);vec3 q=lp/.60;vec4 r=texture(bark_color,q.zy)*w.x+texture(bark_color,q.xz)*w.y+texture(bark_color,q.xy)*w.z;vec4 nx=texture(bark_nra,q.zy),ny=texture(bark_nra,q.xz),nz=texture(bark_nra,q.xy);vec4 nr=nx*w.x+ny*w.y+nz*w.z;if(ambientcg_pbr){NORMAL=normalize(bark_normal(n,VERTEX,q.zy,nx.rg*2.0-1.0)*w.x+bark_normal(n,VERTEX,q.xz,ny.rg*2.0-1.0)*w.y+bark_normal(n,VERTEX,q.xy,nz.rg*2.0-1.0)*w.z);}rgb=ambientcg_pbr?r.rgb*mix(vec3(.76),vec3(1.08),clamp(rgb,vec3(0),vec3(1))):rgb*r.rgb;rgb=mix(rgb,rgb*vec3(.76,1.18,.70),smoothstep(.17,.45,h)*.45);rough=nr.b;ao=nr.a;}
 ALBEDO=rgb*variation;ALPHA=alpha;ALPHA_SCISSOR_THRESHOLD=.40;ROUGHNESS=rough;AO=ao;AO_LIGHT_AFFECT=.30;BACKLIGHT=ALBEDO*back;SPECULAR=.12;
}
