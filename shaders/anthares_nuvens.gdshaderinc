uniform sampler2D nuvens:source_color,filter_linear_mipmap,repeat_enable;
uniform float proporcao;
uniform vec2 desvia;
uniform float relogio;
uniform float sentenca;
vec3 ceu_duelo(vec2 tela){
 vec2 p=(tela-vec2(.5,.5))*vec2(proporcao,1.)-desvia;
 vec2 uv=p*.57+vec2(.4+relogio*.006,.43);
 float n=dot(texture(nuvens,uv).rgb,vec3(.31,.5,.19));
 float luz=clamp(.39-p.y*.62-p.x*.23,0.,1.);
 vec3 fundo=mix(vec3(.23,.102,.15),vec3(1.,.59,.20),luz);
 vec3 cor=mix(fundo,mix(vec3(.64,.35,.27),vec3(1.,.94,.60),luz),smoothstep(.02,.44,n));
 cor+=vec3(.4,.19,.045)*exp(-length(p+vec2(.23,.34))*2.);
 return cor*(.94-.36*sentenca);
}
