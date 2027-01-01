shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float tempo=0.0;
uniform float forca=0.0;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
 vec2 i=floor(p), f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
float gauss(float x){return exp(-x*x);}
float fbm(vec2 p){return .57*noise2(p)+.29*noise2(p*2.03+vec2(8,12))+.14*noise2(p*4.13+vec2(21,2));}
void vertex(){
 vec3 s=vec3(length(MODELVIEW_MATRIX[0].xyz),length(MODELVIEW_MATRIX[1].xyz),length(MODELVIEW_MATRIX[2].xyz));
 MODELVIEW_MATRIX[0]=vec4(s.x,0,0,0);
 MODELVIEW_MATRIX[1]=vec4(0,s.y,0,0);
 MODELVIEW_MATRIX[2]=vec4(0,0,s.z,0);
}
void fragment(){
 float u=1.0-UV.y;
 float across=(UV.x-.5)*2.0;
 float cloud=fbm(vec2(across*4.0+2.3,u*6.0-tempo*9.0));
 float taper=smoothstep(-.08,.15,u)*(1.0-smoothstep(.36,1.0,u));
 float center=.22*sin(u*8.0-tempo*10.0)+.11*sin(u*18.0+tempo*7.0);
 float fog=gauss((across-center)/(.32+.27*u))*taper*smoothstep(.24,.67,cloud)*.42;
 float f=0.0;
 for(int j=0;j<3;j++){
  float w=center+(float(j)-1.0)*(.15+.35*u)+.15*sin(u*12.0+tempo*9.0+float(j)*2.2)*u;
  float width=.10*(1.0-u)+.025;
  f+=gauss((across-w)/width)*taper*smoothstep(.22,.58,cloud)*.55;
 }
 ALBEDO=mix(vec3(.15,.67,.54),vec3(.31,.86,.71),clamp(f,0.0,1.0));
 ALPHA=clamp((f+fog)*forca,0.0,1.0);
}
