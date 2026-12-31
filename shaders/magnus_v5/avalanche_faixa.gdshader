shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform float progress=0.0;
uniform float retreat=-0.1;
uniform float elapsed=0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 float p=UV.x;float c=abs(UV.y*2.0-1.0);
 float n=noise(vec2(p*20.0-elapsed*6.0,UV.y*10.0));
 float taper=smoothstep(0.0,0.17,p)*(1.0-smoothstep(0.83,1.0,p));
 float rim=(1.0-smoothstep(0.35+0.21*n,0.97,c));
 float core=1.0-smoothstep(0.02,0.39,c);
 vec3 fire=mix(vec3(0.86,0.09,0.012),vec3(1.0,0.69,0.15),core);
 ALBEDO=fire;EMISSION=fire*core*0.45;
 ALPHA=rim*taper*(0.56+0.44*n)*(1.0-smoothstep(progress,progress+0.045,p))*smoothstep(retreat-0.04,retreat+0.03,p+0.06*n);
}
