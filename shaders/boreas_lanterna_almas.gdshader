shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
uniform float forca = 1.0;
#include "res://shaders/boreas_ruido.gdshaderinc"
vec4 lanterna_almas(vec2 uv,float t){
 vec2 p=uv-.5;
 float vapor=0.,core=0.;
 for(int k=0;k<3;k++){
  float j=float(k);
  float side=k==1?1.:-1.;
  float h=(p.y+.49);
  float phase=t*2.4+j*2.1;
  float start=k==0?.12:(k==1?.36:.58);
  float end=k==0?.91:(k==1?.78:.97);
  float s=clamp((h-start)/max(.1,end-start),0.,1.);
  float fade=smoothstep(0.,.18,s)*(1.-smoothstep(.67,1.,s));
  float x;
  if(k==0) x=-.19-.13*sin(s*3.14159)+.19*s+.055*sin(s*7.0-phase);
  else if(k==1) x=.20+.095*sin(s*4.5+phase*.55)-.22*s;
  else x=-.04+.13*sin(s*4.5+phase*.65)+.10*s;
  float n=fbm(vec2(s*7.-t*1.7,j*4.8+p.x*6.0));
  float taper=(.011+.027*sin(s*3.14159))*(.75+.35*n);
  float d=abs(p.x-x);
  float gap=smoothstep(.20,.48,n)*fade;
  float strength=k==2?.44:(k==1?.68:.94);
  core=max(core,(1.-smoothstep(taper*.20,taper,d))*gap*strength);
  vapor=max(vapor,(1.-smoothstep(taper*.5,taper*2.7,d))*gap*.58*strength);
 }
 float proximity=1.-smoothstep(.11,.48,length(p*vec2(1.,.86)));
 float haze=proximity*fbm(p*7.+vec2(0.,-t*.95))*.12;
 float motes=0.;
 for(int i=0;i<3;i++){
  float q=float(i);
  float life=fract(t*.65+q*.337);
  vec2 c=vec2((q-1.)*.20+.065*sin(t*2.0+q*2.8),-.18+life*.53);
  float spark=1.-smoothstep(.010,.028,length(p-c));
  motes=max(motes,spark*sin(life*3.14159)*.48);
 }
 float alpha=clamp(vapor*.52+core*.58+haze+motes*.65,0.,.91);
 vec3 color=mix(vec3(.025,.53,.43),vec3(.10,.92,.73),clamp(vapor+core*.4,0.,1.));
 color=mix(color,vec3(.80,1.,.94),clamp(core*.78+motes,0.,1.));
 return vec4(color,alpha);
}

void vertex(){
    vec3 meio=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
    meio.z+=.20; meio.y+=.075;
    VERTEX=meio+vec3(VERTEX.x*length(MODEL_MATRIX[0].xyz),VERTEX.y*length(MODEL_MATRIX[1].xyz),0.);
}
void fragment(){
    vec4 c=lanterna_almas(vec2(UV.x,1.-UV.y),TIME);
    ALBEDO=c.rgb; ALPHA=c.a*forca;
}
