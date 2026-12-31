shader_type spatial;
// Lâmina Acesa — três fitas curvas cruzadas, ancoradas na base da lâmina.
// UV.y percorre a arma, da guarda à ponta. A cinética vem da pose real do osso.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float tempo = 0.0;
uniform float comprimento = 1.56;
uniform float vigor : hint_range(0.0, 1.0) = 0.0;
uniform float nivel : hint_range(0.0, 3.0) = 1.0;
uniform float opacidade : hint_range(0.0, 1.0) = 1.0;
uniform vec2 arrasto = vec2(0.0);
varying flat float fase;

float hash2(vec2 p) {
	p = fract(p * vec2(0.1031, 0.11369));
	p += dot(p, p.yx + 19.19);
	return fract(p.x * p.y * 31.31);
}
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	float s = UV.y;
	fase = COLOR.r * 9.0;
	// A parte sobre o metal permanece presa à arma. A extensão de plasma cede à inércia.
	float livre = smoothstep(0.36, 1.0, s);
	vec2 onda = vec2(sin(s * 9.0 + tempo * 7.1), cos(s * 8.0 + tempo * 5.3)) * (0.025 + livre * 0.065);
	vec2 dobra = (onda + arrasto * 0.9) * livre;
	VERTEX.xz = VERTEX.xz * (0.91 + 0.075 * nivel) + dobra;
	VERTEX.y = -s * comprimento;
}
// Uma língua afunila, curva e se desfaz para trás em vez de ficar presa à silhueta.
float lingua(float x, float s, float inicio, float l, float lado, float phi) {
	float u = (inicio - s) / l;
	float q = clamp(u, 0.0, 1.0);
	float centro = lado * (0.23 + 0.48 * q + 0.13 * sin(q * 5.4 + phi) * q);
	float raio = (0.13 + 0.09 * sin(q * 3.14159)) * pow(max(0.0, 1.0 - q), 0.76);
	float mascara = smoothstep(-0.025, 0.028, raio - abs(x - centro));
	mascara *= 1.0 - smoothstep(0.86, 1.0, abs(x));
	return mascara * smoothstep(0.0, 0.11, u) * (1.0 - smoothstep(0.90, 1.0, u));
}
void fragment() {
	float s = UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = tempo;
	// Gases correm da ponta para a guarda; diferentes escalas quebram a sincronia.
	float n = ruido(vec2(x * 2.8 + fase, s * 6.5 + t * 4.1));
	float n2 = ruido(vec2(x * 6.0 + fase * 1.31, s * 13.0 + t * 8.0));
	float n3 = ruido(vec2(x * 3.0 + fase * 0.73, s * 9.2 + t * 5.2));
	float b = n * 0.63 + n2 * 0.37;
	float taper = pow(max(0.0, 1.0 - s), 0.68);
	// Uma silhueta larga e quente na base, recortada em línguas finas e pontudas.
	// O núcleo axial é contido: as línguas têm silhuetas próprias e não apenas ruído.
	float width = (0.32 + 0.32 * sin(pow(s, 0.75) * 3.14159)) * taper;
	width *= 0.82 + 0.43 * n3;
	width += (b - 0.48) * 0.33 * taper;
	width = max(width, 0.008);
	float centro = (ruido(vec2(s * 7.8 + t * 3.4, fase + 1.1)) - 0.5) * 0.23 * sin(s * 3.14159);
	float q = abs(x - centro);
	float edge = width - q;
	float chama = smoothstep(-0.022, 0.035, edge);
	float fios = smoothstep(0.34, 0.68, b + (1.0 - q) * 0.13);
	chama *= mix(0.48 + 0.52 * fios, 1.0, smoothstep(0.02, 0.17, edge));
	float l1 = lingua(x, s, 0.49 + 0.07 * sin(t * 5.1 + fase), 0.28 + 0.08 * sin(t * 3.8 + fase), 1.0, t * 4.1 + fase);
	float l2 = lingua(x, s, 0.68 + 0.07 * sin(t * 4.0 + fase + 2.1), 0.31 + 0.06 * sin(t * 5.7), -1.0, t * 4.8 + fase + 1.7);
	float l3 = lingua(x, s, 0.91 + 0.035 * sin(t * 6.2 + fase), 0.30 + 0.055 * cos(t * 3.3 + fase), 1.0, t * 5.2 + fase + 3.2);
	float l4 = lingua(x, s, 0.31 + 0.045 * cos(t * 4.9 + fase), 0.20 + 0.035 * sin(t * 6.2), -1.0, t * 4.0 + fase);
	float linguas = max(max(l1, l2), max(l3 * 0.75, l4 * 0.75)) * (0.50 + 0.50 * n);
	float calor = smoothstep(0.02, 0.32, edge) * (0.60 + 0.40 * n2);
	vec3 carmim = vec3(0.86, 0.026, 0.013);
	vec3 laranja = vec3(1.0, 0.25, 0.022);
	vec3 ouro = vec3(1.0, 0.72, 0.19);
	vec3 claro = vec3(1.0, 0.98, 0.67);
	vec3 cor = mix(carmim, laranja, max(smoothstep(0.015, 0.15, edge), linguas * 0.46));
	cor = mix(cor, ouro, smoothstep(0.14, 0.57, calor));
	// Veios quentes correm no sentido axial e separam a brasa do plasma.
	float veio = smoothstep(0.46, 0.74, n2) * smoothstep(0.12, 0.33, edge);
	cor = mix(cor, claro, veio * 0.72);
	chama = max(chama, linguas * 0.90);
	float raiz = smoothstep(0.0, 0.09, s);
	float ponta = 1.0 - smoothstep(0.89, 1.0, s);
	// A energia escurece e se desfaz por erosão quando a passiva expira.
	float erosao = smoothstep(0.0, 0.25, vigor + (n * 0.65 + n2 * 0.35) - 0.64);
	ALBEDO = cor;
	ALPHA = chama * raiz * ponta * erosao * vigor * opacidade * (0.58 + 0.36 * calor);
}
