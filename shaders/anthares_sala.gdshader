shader_type canvas_item;
// Sala do Duelo Real, só na tela de quem está nele: fora do anel o mundo vira céu vermelho escuro, e a estrela
// gigante ocupa o alto da tela. Tudo em px da tela. Uma passada, sem textura e sem ler a tela.

uniform vec2 tela = vec2(1920.0, 1080.0);
uniform vec2 centro = vec2(960.0, 540.0);   // centro do anel
uniform vec2 raio = vec2(400.0, 260.0);     // meia largura e meia altura do anel
uniform float corpo = 120.0;                // altura de um herói: o alto dele não é cortado
uniform float forca : hint_range(0.0, 1.0) = 0.0;
uniform float fim : hint_range(0.0, 1.0) = 0.0;   // o anel fechando: a estrela incha

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1.0, 0.0)), f.x), mix(sorte(i + vec2(0.0, 1.0)), sorte(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * tela;
	// dentro do anel (e do corpo de quem está nele) o chão continua à vista, só avermelhado
	vec2 d = px - centro;
	d.y = d.y > 0.0 ? d.y : min(0.0, d.y + corpo);
	float e = length(d / raio);
	float fora = smoothstep(1.0, 1.14, e);

	vec2 q = px / tela.y;
	float nuvem = ruido(q * 2.6 + vec2(TIME * 0.02, 0.0)) * 0.6 + ruido(q * 6.5 - vec2(TIME * 0.03, 0.0)) * 0.4;
	vec3 ceu = mix(vec3(0.030, 0.006, 0.014), vec3(0.20, 0.020, 0.030), smoothstep(0.35, 0.85, nuvem));
	vec2 g = floor(px / 26.0);
	float s = sorte(g);
	vec2 onde = (g + 0.2 + 0.6 * vec2(sorte(g + 3.1), sorte(g + 8.7))) * 26.0;
	ceu += vec3(1.0, 0.78, 0.66) * step(0.90, s) * smoothstep(2.0, 0.4, length(px - onde)) * (0.55 + 0.45 * sin(TIME * 2.0 + s * 90.0));

	// a estrela: disco no alto da tela, com granulação que ferve e a beirada mais escura
	float r = 0.98 + 0.10 * fim;
	vec2 c = vec2(tela.x / tela.y * 0.5, -0.70);
	vec2 v = q - c;
	float l = length(v) / r;
	vec2 w = v * 11.0 + vec2(ruido(v * 6.0 + TIME * 0.05), ruido(v * 6.0 + 9.0 - TIME * 0.05)) * 2.2;   // entorta a malha: vira célula, não quadrado
	float grao = ruido(w + TIME * 0.08) * 0.45 + ruido(w * 2.7 - TIME * 0.12) * 0.32 + ruido(w * 6.1 + TIME * 0.2) * 0.23;
	vec3 sol = mix(vec3(0.62, 0.035, 0.02), vec3(0.98, 0.33, 0.10), smoothstep(0.32, 0.60, grao));
	sol = mix(sol, vec3(1.0, 0.70, 0.36), smoothstep(0.60, 0.74, grao) * 0.7);
	sol *= mix(1.0, 0.62, smoothstep(0.80, 1.0, l));
	float borda = 1.0 + 0.012 * (ruido(vec2(atan(v.y, v.x) * 14.0, TIME * 0.6)) - 0.5);
	float disco = smoothstep(borda, borda - 0.006, l);
	float halo = pow(clamp(1.0 - (l - 1.0) / 0.55, 0.0, 1.0), 2.4) * (1.0 - disco);
	ceu = mix(ceu + vec3(0.95, 0.20, 0.08) * halo * 0.75, sol, disco);

	// o véu de dentro é leve: dá para ver o chão, o rival e os golpes
	COLOR = vec4(mix(vec3(0.75, 0.06, 0.03), ceu, fora), forca * mix(0.16, 0.985, fora));
}
