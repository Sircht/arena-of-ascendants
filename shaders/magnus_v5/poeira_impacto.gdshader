shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float opacity=0.0;
uniform float phase=0.0;
uniform vec3 tint:source_color=vec3(0.44,0.32,0.21);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 p=UV*2.0-1.0;float rr=length(p);
 float n=noise(p*4.0+vec2(phase*0.34,-phase*0.21))*0.65+0.35*noise(p*11.0+phase);
 float cloud=(1.0-smoothstep(0.30,1.02,rr+(n-0.50)*0.38))*smoothstep(0.12,0.65,n);
 ALBEDO=tint*(0.78+0.35*n);ALPHA=cloud*opacity;
}
