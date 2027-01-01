shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;
uniform float tempo = 0.0;
uniform float opacidade = 0.94;
uniform vec3 cor : source_color = vec3(0.31,0.90,0.80);
uniform vec3 beira : source_color = vec3(0.78,1.0,0.93);
varying vec3 corpo;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
 vec2 i=floor(p), f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p){return .57*noise2(p)+.29*noise2(p*2.03+vec2(8,12))+.14*noise2(p*4.13+vec2(21,2));}
void vertex(){
 corpo=VERTEX;
 float solto=1.0-smoothstep(0.0,0.7,VERTEX.y);
 float fase=tempo*3.0+VERTEX.y*9.0;
 VERTEX.x+=sin(fase)*.10*solto;
 VERTEX.z+=cos(fase*.8)*.06*solto;
}
void fragment(){
 float fr=smoothstep(.35,.85,1.0-abs(dot(normalize(NORMAL),VIEW)));
 float cloud=fbm(vec2(corpo.x*22.0+corpo.z*11.0,corpo.y*13.0-tempo*7.0));
 float factor=smoothstep(.16,.59,corpo.y);
 float dissolve=smoothstep(.20,.64,factor+(cloud-.50)*.85);
 float pe=smoothstep(.10,.60,corpo.y)*(.10+.90*dissolve)*smoothstep(0.0,.10,corpo.y);
 ALBEDO=mix(cor,beira,fr);
 ALPHA=clamp(opacidade*(.62+.38*fr)*pe,0.0,1.0);
}
