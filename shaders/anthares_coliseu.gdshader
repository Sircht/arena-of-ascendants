shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
#include "anthares_nuvens.gdshaderinc"
uniform sampler2D laje:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D bronze:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D tecido:source_color,filter_linear_mipmap,repeat_enable;
varying vec2 pedra_uv;
varying float pano;
void vertex(){
 pano=UV.y;
 pedra_uv=abs(NORMAL.y)>.5?VERTEX.xz:vec2(abs(NORMAL.x)>abs(NORMAL.z)?VERTEX.z:VERTEX.x,VERTEX.y);
 pedra_uv*=.17;
 VERTEX.x+=pano*.28*sin(relogio*3.+VERTEX.z*1.8+VERTEX.y*2.6);
 VERTEX.z+=pano*.14*sin(relogio*4.+VERTEX.x*2.);
}
void fragment(){
 vec3 c=COLOR.rgb;
 vec3 pedra=texture(laje,pedra_uv).rgb;
 vec3 liga=texture(bronze,pedra_uv).rgb;
 float trama=texture(tecido,UV*vec2(.66,1.7)).r;
 if(pano>.0){
  float x=abs(UV.x-.5)*2.;
  float y=UV.y;
  float divisa=abs(y-.63+.19*x);
  float ponta=length(vec2(x,(y-.345)*4.6));
  float ouro=max(smoothstep(.83,.91,x),1.-smoothstep(.022,.036,divisa));
  ouro=max(ouro,1.-smoothstep(.045,.105,abs(ponta-.58)));
  c=mix(c,vec3(1.,.13,.035),1.-smoothstep(.37,.43,ponta));
  c=mix(c,vec3(1.,.64,.19),ouro)*(.8+.17*sin(17.*UV.x+relogio*2.+y*6.));
 }
 if(pano<=.0){
  bool metal=COLOR.r>COLOR.b*1.8;
  c*=metal?liga*1.58:mix(pedra*1.18,vec3(.65,.59,.56),.46);
 }else{
  c*=.48+.68*trama;
 }
 float altura=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).y;
 float penumbra=smoothstep(-5.,1.7,altura);
 vec3 pedra_final=mix(c,vec3(.22,.16,.26),.12)*(.45+.50*penumbra)*(.96-.36*sentenca);
 ALBEDO=mix(ceu_duelo(SCREEN_UV),pedra_final,smoothstep(-10.,-2.0,altura));
}
