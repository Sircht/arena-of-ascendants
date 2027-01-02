shader_type spatial;
// Elo da lanterna do Mori: um ramo de lírios de cada ligado até a lanterna. É uma fita só, virada para a câmera.
// Skin Grand Circus (circo = 1): cordão de lâmpadas com bandeirinhas e estrelas de ouro no lugar do ramo.
// Flor e galho têm tamanho fixo em metros: ligação mais longa ganha mais flores, não flores esticadas.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;

uniform vec3 de;                                       // o ligado
uniform vec3 ate;                                      // a lanterna
uniform vec3 cor : source_color = vec3(1.0, 0.66, 0.25);   // luz da vela em volta das flores
uniform float largura = 0.34;                          // meia largura da fita, em metros
uniform float circo = 0.0;
uniform float ativo : hint_range(0.0, 1.0) = 0.0;

varying float metros;

void vertex() {
	metros = distance(de, ate);
	vec3 p = mix(de, ate, UV.x);
	vec3 lado = normalize(cross(ate - de, CAMERA_POSITION_WORLD - p));
	VERTEX = p + lado * (UV.y - 0.5) * 2.0 * largura;
}

vec4 por_cima(vec4 baixo, vec4 cima) {
	return vec4(mix(baixo.rgb, cima.rgb, cima.a), max(baixo.a, cima.a));
}

vec4 lirios(float m, float y) {
	float onda = 0.07 * sin(m * 4.0);
	vec4 r = vec4(vec3(0.05, 0.16, 0.1), smoothstep(0.065, 0.045, abs(y - onda)));
	r = por_cima(r, vec4(vec3(0.36, 0.66, 0.3), smoothstep(0.04, 0.025, abs(y - onda))));
	// folhas alternadas
	float cf = floor(m / 0.4);
	vec2 f = vec2(mod(m, 0.4) - 0.2, y - onda);
	f.y *= mod(cf, 2.0) < 0.5 ? 1.0 : -1.0;
	f = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * (f - vec2(0.0, 0.1));
	float folha = length(f * vec2(1.0, 2.6));
	r = por_cima(r, vec4(vec3(0.05, 0.16, 0.1), smoothstep(0.16, 0.145, folha)));
	r = por_cima(r, vec4(mix(vec3(0.5, 0.78, 0.38), vec3(0.24, 0.52, 0.26), smoothstep(0.0, 0.13, folha)), smoothstep(0.13, 0.115, folha)));
	// lírio de seis pétalas a cada 1,1 m, girando devagar
	float cl = floor(m / 1.1);
	vec2 p = vec2(mod(m, 1.1) - 0.55, y - 0.03);
	float d = length(p);
	float g = atan(p.y, p.x) + cl * 1.3 + TIME * 0.4;
	float ponta = abs(fract(g * 0.95493) - 0.5) * 2.0;      // seis pétalas de ponta fina
	float petala = 0.09 + 0.24 * (1.0 - pow(1.0 - ponta, 0.75));
	r = por_cima(r, vec4(cor, smoothstep(0.34, 0.1, d) * 0.45));
	r = por_cima(r, vec4(vec3(0.42, 0.36, 0.4), smoothstep(petala + 0.03, petala + 0.01, d)));
	r = por_cima(r, vec4(mix(vec3(1.0, 0.93, 0.72), vec3(1.0), smoothstep(0.05, 0.18, d)), smoothstep(petala, petala - 0.02, d)));
	float nervura = smoothstep(0.75, 1.0, ponta) * smoothstep(0.07, 0.1, d) * smoothstep(petala, petala - 0.1, d);
	r.rgb = mix(r.rgb, vec3(0.78, 0.84, 0.66), nervura * 0.6);
	float estame = smoothstep(0.03, 0.015, abs(d - 0.085)) * step(0.6, cos(g * 6.0));
	return por_cima(r, vec4(vec3(1.0, 0.58, 0.1), max(estame, smoothstep(0.045, 0.03, d))));
}

vec4 cordao(float m, float y) {
	float onda = 0.06 * cos(m * 5.712);                         // um arco por vão de 1,1 m, preso nas estrelas
	float fio = abs(y - onda);
	// bandeirinhas penduradas, uma vermelha e uma creme
	float cb = floor(m / 0.275);
	vec2 b = vec2((fract(m / 0.275) - 0.5) * 0.275, y - onda);
	float larg = 0.115 * (1.0 - clamp(b.y / 0.24, 0.0, 1.0));
	float band = step(0.0, b.y) * step(b.y, 0.24) * smoothstep(0.0, 0.015, larg - abs(b.x));
	float beira = step(0.0, b.y) * step(b.y, 0.27) * smoothstep(-0.03, -0.015, larg - abs(b.x));
	vec4 r = vec4(vec3(0.20, 0.03, 0.06), beira * 0.9);
	r = por_cima(r, vec4(mod(cb, 2.0) < 0.5 ? vec3(0.86, 0.09, 0.11) : vec3(1.0, 0.93, 0.80), band));
	r = por_cima(r, vec4(vec3(0.25, 0.10, 0.04), smoothstep(0.055, 0.035, fio)));
	r = por_cima(r, vec4(vec3(1.0, 0.76, 0.30), smoothstep(0.030, 0.018, fio)));
	// lâmpadas entre as bandeirinhas
	vec2 l = vec2((fract(m / 0.275 + 0.5) - 0.5) * 0.275, y - onda);
	float d = length(l);
	float pisca = 0.6 + 0.4 * sin(TIME * 6.0 + floor(m / 0.275 + 0.5) * 2.1);
	r = por_cima(r, vec4(cor, exp(-d * d / 0.010) * 0.75 * pisca));
	r = por_cima(r, vec4(vec3(1.0, 0.97, 0.84), smoothstep(0.052, 0.040, d)));
	// estrela de oito pontas a cada 1,1 m, girando devagar
	vec2 p = vec2(mod(m, 1.1) - 0.55, y + 0.04);
	d = length(p);
	float ponta = abs(fract((atan(p.y, p.x) + TIME * 0.5) * 1.27324) - 0.5) * 2.0;
	float e = 0.10 + 0.19 * pow(ponta, 1.5);
	r = por_cima(r, vec4(cor, smoothstep(0.32, 0.1, d) * 0.45));
	r = por_cima(r, vec4(vec3(0.42, 0.20, 0.05), smoothstep(e + 0.03, e + 0.01, d)));
	return por_cima(r, vec4(mix(vec3(1.0, 0.97, 0.80), vec3(1.0, 0.72, 0.20), smoothstep(0.04, 0.20, d)), smoothstep(e, e - 0.02, d)));
}

void fragment() {
	float y = (UV.y - 0.5) * 2.0 * largura;
	vec4 r = circo > 0.5 ? cordao(UV.x * metros, y) : lirios(UV.x * metros, y);
	ALBEDO = r.rgb;
	ALPHA = r.a * ativo;
}
