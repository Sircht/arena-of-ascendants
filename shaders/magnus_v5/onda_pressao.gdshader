shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform float phase=0.0;
uniform float strength=1.0;
uniform float heat=1.0;
uniform bool molten=false;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 float u=UV.x;float v=UV.y;
 float n=noise(vec2(u*37.0,v*8.0-phase*4.0));float n2=noise(vec2(u*92.0,v*13.0));
 float front=smoothstep(0.23+0.29*n,0.76,v)*(1.0-smoothstep(0.80,1.0,v));
 float dust=smoothstep(0.0,0.24,v)*(1.0-smoothstep(0.62,0.96,v))*smoothstep(0.18,0.68,n);
 float broken=smoothstep(phase*0.75-0.12,phase*0.75+0.07,n*0.70+n2*0.30);
 float edge=smoothstep(0.0,0.035,u)*smoothstep(0.0,0.035,1.0-u);
 vec3 warm=molten?vec3(1.0,0.24,0.022):vec3(0.78,0.48,0.24);
 ALBEDO=mix(warm,vec3(1.0,0.78,0.38),front*heat);
 EMISSION=molten?warm*front*0.45:vec3(0.0);
 ALPHA=max(dust*0.28,front*(molten?0.90:0.70))*strength*edge*broken;
}
