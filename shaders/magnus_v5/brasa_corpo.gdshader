shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform float time=0.0;
uniform float strength=0.0;
uniform float phase=0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 float h=UV.y;
 float n=noise(vec2(UV.x*7.0+phase,h*5.0-time*3.5));
 float x=abs((UV.x-0.5)*2.0+(n-0.5)*h*0.70);
 float shape=(1.0-smoothstep(0.22*(1.0-h),0.75*(1.0-h)+0.06,x))*smoothstep(0.0,0.14,h)*(1.0-smoothstep(0.66,1.0,h));
 float hot=1.0-smoothstep(0.06,0.52,x);
 vec3 c=mix(vec3(0.76,0.075,0.009),vec3(1.0,0.54,0.055),hot);
 ALBEDO=c;EMISSION=c*hot*0.28;ALPHA=shape*strength*(0.43+0.57*n);
}
