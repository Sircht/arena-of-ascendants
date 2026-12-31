shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
#include "tons.gdshaderinc"
uniform vec4 cor:source_color=vec4(1.,.478,.11,1.);
uniform vec4 centro:source_color=vec4(1.,.941,.643,1.);
uniform float t;
uniform bool fim;
varying float fase;
void vertex(){
 float u=UV.x;
 float v=UV.y*2.-1.;
 float j=VERTEX.z;
 float age=fim?.24+t:t;
 float burst=fim?1.-pow(1.-clamp(t/.16,0.,1.),3.):0.;
 float turn=1.38+min(age,.3)*TAU/.30+j*PI;
 float rise=sin(PI*u);
 float grow=.24+.76*smoothstep(0.,.079,age);
 float curl=2.75*u*u*grow;
 float a=turn-curl+v*.19*(1.-u);
 float r=.66+grow*(3.09*pow(u,.84)+v*(.14+.94*rise));
 float z=1.44-.96*u+rise*(.34+.51*v+.21*sin(u*14.-age*32.+j));
 if(fim){
  a=mix(a,turn-3.28*u+.19*burst,burst);
  r=mix(r,3.18+.83*v+.25*sin(23.*u+age*20.),burst);
  z=mix(z,.13+(v+1.)*(.69+.54*sin(18.*u+j+age*24.))*(1.-smoothstep(.15,.42,t)),burst);
 }
 VERTEX=vec3(cos(a)*r,z,sin(a)*r);
 fase=age+j*.19;
}
void fragment(){
 float u=UV.x;
 float v=UV.y*2.-1.;
 
 float lift=fim?smoothstep(.0,.10,t):0.;
 float life=fim?1.-smoothstep(.13,.45,t):smoothstep(0.,.025,t)*(1.-smoothstep(.20,.35,t));
 vec2 p=vec2(u*9.-fase*13.+v*.95,v*1.8-fase*3.);
 float n=cv_ruido(p)*.64+cv_ruido(p*2.45+3.2)*.36;
 float taper=mix(.38+.62*sin(PI*pow(u,.86)),.83+.17*sin(PI*u),lift);
 float core=abs(v+.17*sin(u*9.-fase*25.))*.96;
 float f=.51+n*1.20-core/max(.25,taper)-.53*(1.-life);
 f-=smoothstep(.62,1.,u)*(.9-.84*lift);
 f-=.4*smoothstep(.78,1.,abs(v));
 vec4 c=cv_tons(f,cor.rgb,centro.rgb);
 ALBEDO=c.rgb;
 ALPHA=c.a*mix(1.,smoothstep(0.,.09,u),lift)*life*(1.-smoothstep(.95,1.,abs(v)))*(1.-smoothstep(.90,1.,u));
}
