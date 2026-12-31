shader_type spatial;
// Parede de fogo do Anthares: o anel do duelo e a onda do Q. Línguas de corte seco em três tons, subindo.
// UV.x corre pela parede, UV.y vai de 0 no alto a 1 no chão.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 borda : source_color = vec3(0.62, 0.05, 0.03);
uniform vec3 meio : source_color = vec3(1.0, 0.30, 0.10);
uniform vec3 nucleo : source_color = vec3(1.0, 0.86, 0.52);
uniform float forca : hint_range(0.0, 1.0) = 1.0;
uniform float voltas = 24.0;     // línguas de fogo em toda a parede
uniform float pressa = 2.2;
uniform float pontas = 0.0;      // 1 = as duas pontas da parede somem (onda aberta)

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	i.x = mod(i.x, voltas);
	float x1 = mod(i.x + 1.0, voltas);   // emenda sem risco onde a volta fecha
	return mix(mix(sorte(i), sorte(vec2(x1, i.y)), f.x), mix(sorte(i + vec2(0.0, 1.0)), sorte(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void vertex(){
 if(pontas > .5){
  float a=UV.x*TAU;
  float w=sin(a*2.-TIME*12.)+.49*sin(a*5.+TIME*16.);
  // A faixa frontal segue o arco da malha. Só a cauda oscila.
  float cauda = smoothstep(.16, 1., VERTEX.y);
  VERTEX.x += .302*w*cauda - .32*VERTEX.y;
  VERTEX.y *= 1.+.24*w*cauda;
 }
}

void fragment() {
	float alto = 1.0 - UV.y;
	vec2 p = vec2(UV.x * voltas, UV.y * 1.5 + TIME * pressa);
	float n = ruido(p) * 0.58 + ruido(vec2(p.x * 2.0, p.y * 2.1 + 7.0)) * 0.42;
	float lado = mix(1.0, smoothstep(0.0, 0.28, UV.x) * (1.0 - smoothstep(0.72, 1.0, UV.x)), pontas);
	float corpo = n * 1.25 + 0.22 * lado - alto * 1.12;   // quanto mais alto, só as línguas mais fortes chegam
	if(pontas > .5){
		float onda=sin(17.*UV.x-11.*TIME+alto*4.);
		vec2 q=vec2(5.4*UV.x+.47*onda,3.4*alto-TIME*4.6);
		float rasgo=.72*ruido(q)+.28*ruido(q*2.6+5.);
		corpo+=.30+.17*onda-1.54*smoothstep(.45,.63,rasgo)*smoothstep(.045,.28,alto);
		corpo=max(corpo,.55-abs(alto-.09-.045*onda)*6.);
	}
	float forma = smoothstep(0.10, 0.15, corpo);
	vec3 c = mix(borda, meio, smoothstep(0.22, 0.28, corpo));
	c = mix(c, nucleo, smoothstep(0.62, 0.70, corpo));

	if(pontas > .5){
		c=mix(vec3(.36,.001,.016),vec3(1.,.009,.008),smoothstep(.16,.29,corpo));
		c=mix(c,vec3(1.,.14,.015),smoothstep(.42,.61,corpo));
		c=mix(c,nucleo,smoothstep(.94,1.12,corpo));
		float ponta = smoothstep(0.,.22,min(UV.x,1.-UV.x));
		float frente = alto / max(.015,ponta);
		float faixa = 1.-smoothstep(.10,.19,frente);
		float fio = 1.-smoothstep(.022,.052,abs(frente-.069));
		vec3 arco = mix(vec3(.93,.012,.006),vec3(1.,.29,.026),smoothstep(.0,.045,frente));
		c=mix(c,mix(arco,vec3(1.,.93,.65),fio),faixa);
		lado=max(lado,faixa*smoothstep(0.,.08,min(UV.x,1.-UV.x)));
		forma=max(forma,faixa);
	}
	ALBEDO = c;
	ALPHA = forma * forca * lado;
}
