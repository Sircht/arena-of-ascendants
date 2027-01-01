shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix,shadows_disabled;
#include "res://shaders/chama_viva.gdshaderinc"
uniform float idade;
uniform float camada;
uniform int modo;
uniform vec4 brasa:source_color;
uniform vec4 ouro:source_color;
void vertex(){
 float t=idade;
 float k=1.-pow(1.-t,5.);
 float u=UV.x;
 float v=UV.y*2.-1.;
 float a=u*TAU;
 if(camada<.5){
  float r=.51*(.13+.87*k)*(.75+.21*v+.037*sin(7.*a+1.)+.027*cos(a*11.));
  VERTEX=vec3(cos(a)*r,.036+.045*(1.-t)*(v+1.),sin(a)*r);
 }else if(camada<1.5){
  float b=pow(.5+.5*cos(7.*a+sin(a*3.)*1.4),4.);
  float r=(.14+.36*b)*(.55+.45*v)*(.55+.45*k);
  VERTEX=vec3(cos(a)*r,.05+.17*(1.-k)*b,sin(a)*r);
 }else{
  float w=(.033+.075*exp(-u*6.))*(1.-u*u)*(1.-t);
  VERTEX=vec3(-.44*u+v*w,.045+1.08*u,-.24*u);
 }
}
void fragment(){
 float t=idade;
 float u=UV.x;
 float v=UV.y*2.-1.;
 float n=cv_ruido(vec2(29.*u,3.*v-t*4.));
 float f=1.13-.73*abs(v)+.55*(n-.5);
 if(camada<.5){
  f-=.33*v+smoothstep(.1,.96,t)*1.31;
 }else if(camada<1.5){
  f+=.15-.32*v-smoothstep(.06,.77,t)*1.6;
 }else{
  f+=.35-.52*u-smoothstep(.015,.54,t)*1.94;
 }
 vec4 c=cv_tons(f,brasa.rgb,ouro.rgb);
 ALBEDO=mix(c.rgb,vec3(1.,.98,.86),smoothstep(1.,1.44,f));
 ALPHA=c.a*(1.-smoothstep(.82,1.,abs(v)));
}
