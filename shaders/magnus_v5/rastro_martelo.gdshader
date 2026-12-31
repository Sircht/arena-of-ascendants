shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform float progress=0.0;
uniform float tail=0.0;
uniform float strength=1.0;
uniform float time=0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 float u=UV.x;float v=UV.y;
 float n=noise(vec2(u*9.0-time*4.0,v*16.0));
 float stri=noise(vec2(u*6.0-time*7.0,v*38.0));
 float width=smoothstep(0.0,0.27,u)*smoothstep(0.0,0.22,1.0-u);
 float edge=1.0-smoothstep(0.86,1.0,v);
 float lip=smoothstep(0.66,0.94,v)*edge;
 float blade=smoothstep(0.06+0.20*n,0.45,v)*edge;
 float streak=smoothstep(0.42,0.72,stri)*blade;
 float head=1.0-smoothstep(progress,progress+0.055,u);
 float retreat=smoothstep(tail-0.06,tail+0.04,u+0.052*n);
 vec3 c=mix(vec3(0.61,0.022,0.003),vec3(1.0,0.24,0.018),blade*0.65+streak*0.35);
 c=mix(c,vec3(1.0,0.84,0.24),lip);
 ALBEDO=c;EMISSION=c*(0.30+lip*1.05);
 ALPHA=head*retreat*strength*width*max(blade*(0.27+0.30*n+0.26*streak),lip);
}
