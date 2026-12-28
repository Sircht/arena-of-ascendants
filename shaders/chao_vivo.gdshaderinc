// Chão atingido, no desenho do rastro da Marcha do Rei: pedra queimada, rachaduras acesas que esfriam e beira
// roída. Nada de círculo desenhado em volta.

vec2 ch_sorte(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float ch_ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ch_sorte(i).x, ch_sorte(i + vec2(1.0, 0.0)).x, f.x), mix(ch_sorte(i + vec2(0.0, 1.0)).x, ch_sorte(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// o mesmo ruído dando a volta sem emenda: repete a cada "volta" unidades em x
float ch_volta(vec2 p, float volta) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, volta);
	float x1 = mod(i.x + 1.0, volta);
	return mix(mix(ch_sorte(vec2(x0, i.y)).x, ch_sorte(vec2(x1, i.y)).x, f.x), mix(ch_sorte(vec2(x0, i.y + 1.0)).x, ch_sorte(vec2(x1, i.y + 1.0)).x, f.x), f.y);
}

// distância até a rachadura mais perto: borda entre as duas pedras vizinhas
float ch_rachadura(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 v = vec2(float(x), float(y));
			float d = length(v + ch_sorte(i + v) - f);
			d2 = min(max(d, d1), d2);
			d1 = min(d, d1);
		}
	}
	return d2 - d1;
}
