shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec2 impact_center=vec2(0.0);
uniform float radius=5.625;
uniform float erosion=-0.06;
uniform float elapsed=0.0;
uniform float heat=1.0;
uniform bool wall=false;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 g=wp.xz-impact_center;
 float field=0.49*(1.0-clamp(length(g)/radius,0.0,1.0))+0.36*noise(g*4.7)+0.15*noise(g*19.0);
 if(field<erosion)discard;
 float n=noise(g*3.2+vec2(elapsed*0.45,-elapsed*0.24));
 float m=noise(g*8.5+vec2(-elapsed*0.3,elapsed*0.56));
 float islands=noise(g*1.48+vec2(3.1,8.4));
 float energy=(0.72+0.28*islands)*(1.0-smoothstep(radius*0.55,radius*1.07,length(g)))*heat;
 float melt=smoothstep(0.28,0.75,n*0.72+m*0.28);
 vec3 hot=mix(vec3(0.47,0.045,0.006),vec3(1.0,0.36,0.024),melt);
 hot=mix(hot,vec3(1.0,0.79,0.19),smoothstep(0.67,0.88,n*0.72+m*0.28));
 vec3 cold=vec3(0.035,0.021,0.015)*(0.76+0.40*m);
 if(wall){
  float deep=1.0-smoothstep(-0.36,-0.03,wp.y);
  ALBEDO=mix(vec3(0.23,0.145,0.084)*(0.65+0.45*m),cold+hot*energy*0.52,deep);
 }else{
  ALBEDO=mix(cold,hot,energy*(0.62+0.38*melt));
  EMISSION=hot*energy*0.23;
 }
}
