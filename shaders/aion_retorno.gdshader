shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform vec4 tom:source_color;
uniform float fase;
uniform bool volta;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float a=atan(p.y,p.x);
 float t=volta?fase:1.-fase;
 float k=1.-pow(1.-t,2.);
 float h=fract(a*1.90986+k*2.);
 float gravura=1.-smoothstep(.017,.045,abs(h-.5));
 float marcas=gravura*(1.-smoothstep(.04,.14,abs(r-.78*k)));
 float trilha=1.-smoothstep(.006,.05,abs(r-k*.81));
 float brilho=(1.-smoothstep(.01,.18,abs(r-.76*k)))*.32;
 ALBEDO=mix(tom.rgb,vec3(1.,.95,.74),trilha*.72);
 ALPHA=clamp((trilha+brilho)*sin(3.14159*pow(fase,.73)),0.,1.);
}
