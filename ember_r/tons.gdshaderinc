// Fogo do jogo: o mesmo desenho das correntes em chamas do Duelo Real, para qualquer cor e forma.
// "forma" é a força do fogo no ponto (ruído menos a distância até a base). Três tons de corte seco.

float cv_sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cv_ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cv_sorte(i), cv_sorte(i + vec2(1.0, 0.0)), f.x), mix(cv_sorte(i + vec2(0.0, 1.0)), cv_sorte(i + vec2(1.0, 1.0)), f.x), f.y);
}

// o mesmo ruído dando a volta sem emenda: repete a cada "volta" unidades em x
float cv_ruido_volta(vec2 p, float volta) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, volta);
	float x1 = mod(i.x + 1.0, volta);
	return mix(mix(cv_sorte(vec2(x0, i.y)), cv_sorte(vec2(x1, i.y)), f.x), mix(cv_sorte(vec2(x0, i.y + 1.0)), cv_sorte(vec2(x1, i.y + 1.0)), f.x), f.y);
}

// a beira é a própria cor mais funda: laranja vira vermelho, lilás vira roxo, sem escolher outra cor
vec3 cv_beira(vec3 cor) {
	return cor * cor * 0.72;
}

vec4 cv_tons(float forma, vec3 cor, vec3 nucleo) {
	float fogo = smoothstep(0.42, 0.50, forma);
	vec3 c = mix(cv_beira(cor), cor, smoothstep(0.58, 0.78, forma));
	c = mix(c, nucleo, smoothstep(0.88, 1.08, forma));
	return vec4(c * 1.15, fogo);
}
