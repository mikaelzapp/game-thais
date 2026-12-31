// Local data textures, linear values. Coordinates are in metres.
uniform sampler2D crowns18 : filter_linear, repeat_disable;
uniform sampler2D land18 : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise18 : filter_linear_mipmap, repeat_enable;
uniform vec2 origin18=vec2(-2500.,-1250.);
uniform bool active18=false;
uniform float wind18=1.;
uniform float pine18=1.;
uniform float litter18=1.;
uniform int tier18=1;
vec2 field_uv(vec2 xz){return (xz-origin18)/vec2(600.,500.)+.5;}
float wave18(vec2 p,float t){
 return sin(dot(p,vec2(.31,.14))-t*1.54+.61*sin(p.y*.22+t*.53))+.42*sin(dot(p,vec2(-.61,.37))-t*2.08);
}
float needle18(vec4 f,float noise){
 return clamp(smoothstep(.07,.79,f.r+.27*(noise-.5))*pine18,0.,1.);
}
vec3 hash18(vec3 v){
 vec3 p=fract(v*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yxz+33.33);
 return fract((p.xxy+p.yxx)*p.zyx);
}
float value18(vec3 p){
 vec3 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 vec4 x=vec4(hash18(i).x,hash18(i+vec3(0,1,0)).x,hash18(i+vec3(0,0,1)).x,hash18(i+vec3(0,1,1)).x);
 i.x+=1.;
 vec4 y=vec4(hash18(i).x,hash18(i+vec3(0,1,0)).x,hash18(i+vec3(0,0,1)).x,hash18(i+vec3(0,1,1)).x);
 vec4 xy=mix(x,y,f.x);
 return mix(mix(xy.x,xy.y,f.y),mix(xy.z,xy.w,f.y),f.z);
}
float fbm18(vec3 p){return value18(p)*.57+value18(p.yzx*2.14)*.29+value18(p.zxy*4.3)*.14;}
float fault18(vec3 p){
 vec3 cell=floor(p),r=fract(p);
 vec2 best=vec2(8.);
 for(int i=0;i<8;i++){
  vec3 b=vec3(i&1,(i>>1)&1,(i>>2)&1);
  b*=step(.5,r)*2.-1.;
  vec3 d=b+.22+.56*hash18(cell+b)-r;
  float a=dot(d,d);
  best=vec2(min(best.x,a),min(best.y,max(best.x,a)));
 }
 return sqrt(best.y)-sqrt(best.x);
}
