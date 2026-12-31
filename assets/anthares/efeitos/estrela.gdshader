shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never,shadows_disabled;
#include "res://shaders/chama_viva.gdshaderinc"
uniform int modo;
uniform float idade;
uniform vec4 brasa:source_color=vec4(1.,.29,.13,1.);
uniform vec4 ouro:source_color=vec4(1.,.9,.69,1.);
uniform float camada;
void vertex(){
 float u=UV.x;
 float v=UV.y*2.-1.;
 float t=idade;
 float k=1.-pow(1.-t,4.);
 float h=sin(PI*u);
 float c=camada;
 float a=TAU*u;
 float r=.5;
 float y=.025;
 if(modo<2){
  float lado=modo==0?1.:-1.;
  a=lado*(u-.5)*2.44346;
  r=.49-(1.-k)*.07-(1.-v)*(.061-.043*c)*h-.073*c;
  y=.14+.055*sin(a)*lado+.035*c+.02*v;
 }else if(modo==3){
  float x=.04+.455*u;
  VERTEX=vec3(x,.13+.02*v*c,v*(.009+.043*h*h*h)+c*.032*sin(u*TAU));
 }else if(modo==2 && c<.5){
  VERTEX=vec3(.07+.42*u,.025+.29*(1.-u)*(1.-k)+.045*h*v,.09*v*h);
 }else if(modo==2){
  a=(u-.5)*1.92;
  r=.48*k-.057*(1.-v)*h;
 }else if(modo==5 && c>1.5){
  VERTEX=vec3(.12*v*(1.-u)*(.9-t),u*(1.18-.7*k),.09*v);
 }else if(c<.5){
  r=(.48-.038*(1.-v))*(.16+.84*k);
  y+=.022*v+.07*(.5+.5*v)*pow(.5+.5*cos(8.*a),4.)*(1.-t);
 }else{
  float rays=pow(.5+.5*cos(8.*a),8.);
  r=(.095+.32*rays+.065*cos(4.*a))*(1.+v*.16)*(.7+.3*k);
  y+=.03;
 }
 if(modo!=3 && !(modo==2 && c<.5) && !(modo==5 && c>1.5)){
  VERTEX=vec3(r*cos(a),y,r*sin(a));
 }
}
void fragment(){
 float t=idade;
 float v=UV.y*2.-1.;
 float u=UV.x;
 float c=camada;
 vec2 q=vec2(u*(modo<4?13.:28.)-3.*t+c*7.,v*1.5+t*3.);
 float n=.63*cv_ruido(q)+.37*cv_ruido(q*2.3+3.1);
 float core=1.-abs(v-.28);
 float f=.58+.72*core+.62*(n-.5)-.44*max(0.,-v);
 if(modo<2){
  f-=1.5*smoothstep(.38+1.8*t,.55+1.8*t,u);
  f-=.8*(1.-smoothstep(0.,.08,min(u,1.-u)));
 }
 if(modo==5 && c>1.5)f-=.7*u;
 if(modo==4 || modo==6)f-=.16;
 f-=smoothstep(.30,1.,t)*(1.75-.47*n);
 vec4 col=cv_tons(f,brasa.rgb,ouro.rgb);
 ALBEDO=mix(vec3(.40,.013,.045),col.rgb,smoothstep(.4,.64,f));
 ALPHA=col.a*(1.-smoothstep(.86,1.,abs(v)));
}
