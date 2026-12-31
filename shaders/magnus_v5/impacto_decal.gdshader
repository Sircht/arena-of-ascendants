shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float opacity=0.0;
uniform float heat=0.0;
uniform float strength=1.0;
uniform float erosion=-0.06;
uniform float radius=5.625;
uniform float elapsed=0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 p=UV*2.0-1.0;float r=length(p);float n=noise(p*13.0);
 float rag=noise(p*7.0)*0.13;
 float scar=1.0-smoothstep(0.035,0.42,r+rag);
 float inner=1.0-smoothstep(0.015,0.15,r+0.07*n);
 vec2 ground=p*radius*1.125;
 float field=0.49*(1.0-clamp(length(ground)/radius,0.0,1.0))+0.36*noise(ground*4.7)+0.15*noise(ground*19.0);
 float remain=smoothstep(erosion-0.018,erosion+0.018,field);
 float pocket=1.0-smoothstep(0.025,0.105,r+0.045*noise(p*27.0));
 float lava=noise(ground*6.0+vec2(elapsed*0.45,0.0));
 float molten=pocket*smoothstep(0.16,0.70,lava)*heat;
 vec3 rock=mix(vec3(0.10,0.059,0.03),vec3(0.035,0.018,0.012),inner);
 ALBEDO=mix(rock,mix(vec3(0.78,0.08,0.008),vec3(1.0,0.46,0.035),lava),molten);
 EMISSION=vec3(1.0,0.16,0.012)*molten*0.30;
 ALPHA=opacity*strength*max(scar*(0.36+0.31*n),pocket*0.88)*remain;
}
