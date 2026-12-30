shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
#include "res://shaders/boreas_ruido.gdshaderinc"
uniform vec3 cor_nucleo : source_color = vec3(.20,.85,.72);
uniform float idade = 0.0;
varying vec3 local;
void vertex(){local=VERTEX;}
vec4 nucleo_hibrido(vec3 cor,vec3 p,float t,float fade){
 float n=fbm(vec2(p.x*4.+p.z*2.,p.y*7.-t*5.));
 float veio=pow(max(0.,1.-abs(n-.51)*5.0),3.);
 float onda=pow(max(0.,sin(p.y*19.-t*13.)),5.)*.16;
 vec3 c=mix(cor*.56,vec3(.22,.92,.77),.36+veio*.27+onda);
 c=mix(c,vec3(.80,1.,.95),veio*.43+onda);
 return vec4(c,(.83+.13*veio)*(1.-fade));
}

void fragment(){vec4 c=nucleo_hibrido(cor_nucleo,local,TIME,idade);ALBEDO=c.rgb;ALPHA=c.a;}
