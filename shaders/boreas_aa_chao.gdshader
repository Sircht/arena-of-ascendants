shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float tempo = 0.0;
uniform float k = 0.0;
uniform bool impacto = false;
uniform bool inimigo = false;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
 vec2 i=floor(p), f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p){return .57*noise2(p)+.29*noise2(p*2.03+vec2(8,12))+.14*noise2(p*4.13+vec2(21,2));}
float gauss(float x){return exp(-x*x);}
float ring(float r,float r0,float width){return gauss((r-r0)/width);}
void fragment(){
 vec2 p=(UV-.5)*2.4;
 float r=length(p), a=atan(p.y,p.x), d=tempo;
 vec3 rgb=vec3(0.0);
 if(!impacto){
  float appear=smoothstep(0.0,.08,d);
  float o=appear*(.40+.45*k);
  vec3 edge=inimigo?vec3(.94,.19,.15):vec3(.23,.68,.56);
  vec3 hi=inimigo?vec3(1.0,.50,.37):vec3(.42,.95,.82);
  rgb+=vec3(.05,.27,.25)*exp(-r*r/1.6)*appear*.7;
  rgb+=edge*ring(r,.94,.025)*o;
  rgb+=hi*ring(r,.90,.007)*o*.7;
  rgb+=edge*ring(r,.91,.055)*smoothstep(.92,.97,cos(a*8.0))*o*.8;
 } else {
  float f=exp(-d*8.8), snap=exp(-d*47.0);
  rgb+=vec3(.39,1.0,.79)*exp(-r*r/(.10+d*.95))*f*1.58;
  rgb+=vec3(.94,1.0,.96)*exp(-r*r/.075)*snap*2.25;
  float radius=.10+.86*(1.0-exp(-d*21.0));
  float cloud=fbm(p*9.0+vec2(-d*4.0,d*3.0));
  float lobes=.75+.17*sin(a*7.0+.6)+.12*sin(a*13.0-d*9.0);
  float front=radius*lobes;
  float erosion=smoothstep(.19,.57,cloud+.14*sin(a*11.0+2.0));
  float fade=1.0-smoothstep(.055,.32,d);
  rgb+=vec3(.14,.68,.49)*ring(r,front,.09+.12*d)*erosion*fade*1.35;
  rgb+=vec3(.59,1.0,.84)*ring(r,front,.031)*erosion*fade*.9;
  float rr=.08+.91*(1.0-exp(-d*22.0));
  vec3 bright=inimigo?vec3(1.0,.45,.36):vec3(.56,1.0,.88);
  rgb+=bright*ring(r,rr,.027)*f*1.5;
  rgb+=vec3(.1,.67,.49)*ring(r,rr,.075)*f*.85;
  rgb+=vec3(.31,.84,.69)*ring(r,max(.04,rr-.11),.035)*exp(-d*12.0)*.55;
  rgb+=vec3(.73,1.0,.86)*exp(-r*r/.046)*snap*1.1;
 }
 // Mantém o efeito luminoso dentro do raio comunicado pelo círculo.
 rgb*=1.0-smoothstep(1.0,1.18,r);
 float alpha=clamp(max(max(rgb.r,rgb.g),rgb.b),0.0,1.0);
 ALBEDO=rgb/max(alpha,.001);
 ALPHA=alpha;
}
