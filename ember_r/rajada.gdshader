shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
#include "tons.gdshaderinc"
uniform vec4 cor:source_color=vec4(1.,.478,.11,1.);
uniform vec4 centro:source_color=vec4(1.,.941,.643,1.);
varying vec4 d;
void vertex(){d=INSTANCE_CUSTOM;}
void fragment(){
 float v=d.x;
 float x=(UV.x-.90)*d.z;
 float u=clamp(-x/(.9*d.z),0.,1.);
 float phase=d.y-v*5.;
 float y=(UV.y-.5)*2.;
 y-=u*(.27*sin(6.*u+phase)+.30*(1.-u));
 vec2 p=vec2(5.*u+phase,y*1.75+u);
 float n=.7*cv_ruido(p)+.3*cv_ruido(2.4*p);
 float tail=1.36-.94*u-abs(y)*1.66+(n-.5)*1.23-max(0.,x)*5.;
 float head=1.5-4.45*length(vec2(x,y*.42));
 float cut=smoothstep(.56,.77,cv_ruido(p*.72+2.))*smoothstep(.14,.48,u);
 float flame=max(head,tail-.8*cut-.34*smoothstep(.7,1.,u));
 float perda=smoothstep(.49,.99,v);
 flame-=perda*.52+1.4*smoothstep(-.11,.04,perda*1.2-n-.07);
 vec4 c=cv_tons(flame,cor.rgb,centro.rgb);
 ALBEDO=c.rgb;
 ALPHA=c.a*(1.-smoothstep(.93,1.,u))*(1.-smoothstep(.88,1.,abs(y)));
}
