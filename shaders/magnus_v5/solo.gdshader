shader_type spatial;
render_mode diffuse_burley,cull_disabled;
varying vec3 wp;
uniform float dark=0.0;
uniform int erosion_mode=0;
uniform vec2 impact_center=vec2(0.0);
uniform float radius=5.625;
uniform float erosion=-0.06;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
vec2 hash2(vec2 p){return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 g=wp.xz-impact_center;
 float field=0.49*(1.0-clamp(length(g)/radius,0.0,1.0))+0.36*noise(g*4.7)+0.15*noise(g*19.0);
 if(erosion_mode==1 && field<erosion)discard;
 if(erosion_mode==2 && field>=erosion)discard;

 vec2 p=wp.xz*1.4;vec2 ip=floor(p),fp=fract(p);float d1=99.0,d2=99.0;vec2 id=vec2(0.0);
 for(int y=-1;y<=1;y++){for(int x=-1;x<=1;x++){vec2 g=vec2(float(x),float(y));vec2 h=hash2(ip+g);vec2 v=g+0.18+0.64*h-fp;float d=dot(v,v);if(d<d1){d2=d1;d1=d;id=ip+g;}else if(d<d2){d2=d;}}}
 float seam=smoothstep(0.012,0.064,d2-d1);
 float grain=0.025*sin(wp.x*21.0+wp.z*11.0)+0.02*sin(wp.z*16.0-wp.x*7.0);
 vec3 stone=mix(vec3(0.22,0.18,0.14),vec3(0.46,0.39,0.31),0.84+grain+0.12*hash2(id).x);
 ALBEDO=mix(vec3(0.19,0.15,0.11),stone,seam);ALBEDO*=mix(1.0,0.40,dark);ALBEDO*=mix(0.63,1.0,smoothstep(-0.55,0.0,wp.y));ROUGHNESS=0.94;
}
