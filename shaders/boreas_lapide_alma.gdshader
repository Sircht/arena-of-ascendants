shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
#include "res://shaders/boreas_ruido.gdshaderinc"
uniform sampler2D rachadura : repeat_enable, filter_linear_mipmap;
varying vec3 pos_local;
varying vec2 dado;
vec3 linear(vec3 c) {return mix(pow((c+.055)/1.055,vec3(2.4)),c/12.92,vec3(lessThan(c,vec3(.04045))));}
vec4 tomb(vec3 col,vec3 local,vec3 normal,vec3 view,float t,float damage,float flash,float crack){
  float rim=pow(1.-abs(dot(normalize(normal),normalize(view))),1.6);
  float crossmask=smoothstep(.73,.96,col.g)*smoothstep(.67,.9,col.b);
  float a=fbm(vec2(local.x*5.+local.z,local.y*4.-t*1.7));
  float streak=pow(max(0.,sin((local.y*5.7-a*2.2-t*1.8)*6.283)),5.)*.22;
  float basefade=smoothstep(-.04,.12,local.y);
  float cracked=(1.-smoothstep(.15+damage*.17,.20+damage*.17,crack))*step(.02,damage);
  vec3 c=mix(vec3(.04,.32,.29),vec3(.14,.83,.68),clamp(rim*.75+streak+crossmask*.85+a*.19,0.,1.));
  c=mix(c,vec3(.72,1.,.91),clamp(crossmask+rim*.36+flash*.75,0.,1.));
  c=mix(c,vec3(.02,.26,.24),cracked*.57);
  float op=clamp(.19+rim*.34+crossmask*.55+streak*.18+flash*.25,0.,.84)*basefade;
  return vec4(c,op);
}
vec4 lapide_hibrida(vec3 col,vec3 local,vec3 normal,vec3 view,float t,float damage,float flash,float crack){
 vec4 alma=tomb(col,local,normal,view,t,damage,flash,crack);
 float rim=pow(1.-abs(dot(normalize(normal),normalize(view))),1.3);
 float cruz=smoothstep(.83,.97,col.g)*smoothstep(.74,.93,col.b);
 float borda=smoothstep(.27,.54,col.g)*(1.-cruz);
 // A lápide parece existir: interior nebuloso mas chanfro mais definido.
 vec3 pedra=mix(col*.56,vec3(.12,.46,.40),.32);
 vec3 c=mix(pedra,alma.rgb,.65+cruz*.3);
 c=mix(c,vec3(.025,.26,.23),rim*.24*(1.-cruz));
 c=mix(c,vec3(.83,1.,.93),cruz*.84);
 float op=clamp(.33+rim*.28+borda*.12+cruz*.44+flash*.14,.30,.94)*smoothstep(-.04,.12,local.y);
 op=max(op,alma.a*.91);
 return vec4(c,op);
}

void vertex(){pos_local=VERTEX; dado=INSTANCE_CUSTOM.xy;if(!OUTPUT_IS_SRGB){COLOR.rgb=linear(COLOR.rgb);}}
void fragment(){
    float crack=texture(rachadura,vec2(pos_local.x+pos_local.z,pos_local.y*1.4)*.8).r;
    vec4 c=lapide_hibrida(COLOR.rgb,pos_local,NORMAL,VIEW,TIME,dado.x,dado.y,crack);
    ALBEDO=c.rgb; ALPHA=c.a;
}
