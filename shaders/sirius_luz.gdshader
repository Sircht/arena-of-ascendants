shader_type spatial;
// Toda a luz do Sirius e do Raijin numa chamada de desenho: uma placa por brilho, raio, feixe ou aviso.
// COLOR: cor (azul do time, vermelho do inimigo no que é perigo). INSTANCE_CUSTOM: x = força, y = comprimento em metros,
// z = desenho (0 brilho redondo, 1 raio em zigue-zague, 2 faixa de aviso no chão, 3 feixe, 4 anel no chão,
// 6 feixe da ult: w = grossura do miolo, 7 linha de mira, 8 presa, 9 pedaço de rastro: y = onde começa e w = quanto cobre, de 0 a 1,
// 10 esfera de trovão), w = sorte.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform vec3 ouro = vec3(1.0, 0.82, 0.36);   // fio dourado, da skin (arena3d/sirius_3d.gd)
varying vec4 dados;
varying vec4 tinta;

void vertex() {
	dados = INSTANCE_CUSTOM;
	tinta = COLOR;
}

// distância até uma linha quebrada que muda de lugar várias vezes por segundo
float zigue(float m, float v, float passo, float amplo, float semente) {
	float t = floor(TIME * 18.0) + semente * 37.0;
	float i = floor(m / passo);
	float f = fract(m / passo);
	float a = ch_sorte(vec2(i, t)).x - 0.5;
	float b = ch_sorte(vec2(i + 1.0, t)).x - 0.5;
	return abs(v - mix(a, b, f) * amplo);
}

void fragment() {
	float forca = dados.x;
	vec3 branco = vec3(0.94, 0.98, 1.0);
	vec3 c = tinta.rgb;
	float a = 0.0;
	float v = UV.y * 2.0 - 1.0;
	float m = UV.x * dados.y;
	float pontas = smoothstep(0.0, 0.06, UV.x) * (1.0 - smoothstep(0.94, 1.0, UV.x));
	if (dados.z < 0.5) {
		vec2 q = UV * 2.0 - 1.0;
		float d = length(q);
		float estrela = max(0.0, 1.0 - abs(q.x * q.y) * 26.0) * (1.0 - d);
		a = pow(max(0.0, 1.0 - d), 2.0) * 0.85 + estrela * 0.6;
		c = mix(c, branco, smoothstep(0.55, 1.0, 1.0 - d));
	} else if (dados.z < 1.5) {
		float d = zigue(m, v, 0.30, 1.1, dados.w);
		float d2 = zigue(m + 3.0, v, 0.17, 1.5, dados.w + 0.5);
		float fio = 1.0 - smoothstep(0.05, 0.13, d);
		float halo = 1.0 - smoothstep(0.0, 0.62, d);
		float ramo = (1.0 - smoothstep(0.03, 0.09, d2)) * step(0.55, ch_sorte(vec2(floor(m / 0.5), floor(TIME * 14.0))).x);
		a = max(fio, max(halo * halo * 0.55, ramo * 0.8)) * pontas;
		c = mix(mix(c, ouro, ramo * 0.8), branco, fio);
	} else if (dados.z < 2.5) {
		// aviso: só o contorno e setas fracas; enche enquanto prepara
		float beira = smoothstep(0.86, 0.95, abs(v));
		float cheio = step(UV.x, forca) * 0.20;
		float seta = smoothstep(0.42, 0.5, abs(fract(m * 0.55 - TIME * 1.4 - abs(v) * 0.35) - 0.5)) * 0.22;
		a = max(beira * 0.85, cheio + seta) * smoothstep(0.0, 0.02, UV.x);
	} else if (dados.z < 3.5) {
		// feixe: a largura da placa é a largura que fere
		float n = ch_ruido(vec2(m * 1.6 - TIME * 26.0, v * 2.2));
		float n2 = ch_ruido(vec2(m * 4.0 - TIME * 40.0, v * 5.0));
		float corpo = 1.0 - smoothstep(0.62, 0.98, abs(v) + (n - 0.5) * 0.35);
		float nucleo = 1.0 - smoothstep(0.18, 0.46, abs(v) + (n2 - 0.5) * 0.25);
		float fio = 1.0 - smoothstep(0.04, 0.14, zigue(m, v, 0.55, 1.5, dados.w));
		a = max(corpo * 0.80, max(nucleo, fio)) * forca * smoothstep(0.0, 0.015, UV.x);
		c = mix(mix(c, ouro, clamp(fio + (n2 - 0.55) * 1.5, 0.0, 1.0) * 0.8), branco, max(nucleo * 0.92, fio * 0.4));
	} else if (dados.z < 4.5) {
		vec2 q = UV * 2.0 - 1.0;
		float d = length(q);
		float aro = smoothstep(0.90, 0.95, d) * (1.0 - smoothstep(0.98, 1.0, d));
		float raio = 1.0 - smoothstep(0.02, 0.07, abs(d - 0.80 - (ch_ruido(vec2(atan(q.y, q.x) * 3.0, floor(TIME * 12.0))) - 0.5) * 0.25));
		a = max(aro * 0.9, raio * 0.65) * step(d, 1.0);
		c = mix(c, branco, raio * 0.6);
	} else if (dados.z > 9.5) {
		// esfera de trovão: azul fundo por dentro, casca clara, raios girando na superfície
		vec2 q = (UV * 2.0 - 1.0) * 1.35;
		float d = length(q);
		float bola = 1.0 - smoothstep(0.93, 1.0, d);
		float fundura = sqrt(max(0.0, 1.0 - d * d));
		vec2 s = q / (0.55 + fundura);
		float g = TIME * 2.2;
		s = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * s;
		float veio = 1.0 - smoothstep(0.0, 0.075, abs(ch_ruido(s * 2.6 + vec2(TIME * 1.7, dados.w * 9.0)) - 0.5));
		float veio2 = 1.0 - smoothstep(0.0, 0.05, abs(ch_ruido(s * 4.6 - vec2(0.0, TIME * 2.6)) - 0.5));
		float casca = pow(d, 3.5) * bola;
		c = mix(tinta.rgb * vec3(0.10, 0.20, 0.52), tinta.rgb, casca);
		c = mix(c, branco, clamp(veio * 0.95 + casca * casca * 0.55 + pow(fundura, 9.0) * 0.7, 0.0, 1.0));
		c = mix(c, ouro, veio2 * (1.0 - veio) * 0.75);
		float fora = max(0.0, 1.0 - max(0.0, d - 0.95) / 0.38);
		a = max(bola * 0.96, fora * fora * 0.55 * step(0.93, d));
	} else if (dados.z > 8.5) {
		// rastro contínuo, feito de pedaços: afina e apaga para trás
		float u = dados.y + UV.x * dados.w;
		float n = ch_ruido(vec2(u * 7.0 - TIME * 9.0, v * 1.6 + 3.0)) - 0.5;
		float larg = mix(0.12, 0.92, u * u);
		float q = abs(v + n * 0.30 * (1.0 - u)) / larg;
		float corpo = 1.0 - smoothstep(0.55, 1.0, q);
		float fio = 1.0 - smoothstep(0.06, 0.34, q);
		a = max(corpo * 0.62, fio * 0.95) * smoothstep(0.0, 0.55, u) * forca;
		c = mix(tinta.rgb * vec3(0.35, 0.55, 0.95), branco, fio * u);
	} else if (dados.z > 7.5) {
		// presa: lâmina curva, grossa atrás e afiada na ponta; miolo claro, corpo na cor e contorno fundo
		float x = UV.x;
		float meio = -0.62 + 1.15 * x * x;
		float larg = 0.46 * pow(max(0.0, 1.0 - x), 0.62) * smoothstep(0.0, 0.16, x) + 0.001;
		float n = ch_ruido(vec2(x * 5.0 - TIME * 12.0, v * 2.0 + dados.w * 9.0)) - 0.5;
		float lado = (v - meio) / larg;
		float q = abs(lado) + n * 0.22 * (1.0 - x);
		float corpo = 1.0 - smoothstep(0.90, 1.02, q);
		float miolo = 1.0 - smoothstep(0.10, 0.62, abs(lado + 0.18) + n * 0.25);
		float risco = 1.0 - smoothstep(0.0, 0.06, abs(ch_ruido(vec2(x * 9.0 - TIME * 6.0, lado * 1.4)) - 0.5));
		float brilho_fora = pow(max(0.0, 1.0 - abs(v - meio) / (larg + 0.34)), 2.0) * smoothstep(0.0, 0.2, x) * smoothstep(0.0, 0.12, 1.0 - x);
		c = mix(tinta.rgb * vec3(0.12, 0.28, 0.70), tinta.rgb, 1.0 - smoothstep(0.62, 0.86, q));
		c = mix(c, branco, max(miolo, risco * 0.55 * corpo));
		c = mix(tinta.rgb, c, corpo);
		a = max(corpo, brilho_fora * 0.55);
	} else if (dados.z > 6.5) {
		// linha de mira: fina e firme, acende até o disparo
		float fio = 1.0 - smoothstep(0.10, 0.45, abs(v));
		a = max(fio, (1.0 - abs(v)) * 0.35) * (0.45 + 0.55 * forca);
		c = mix(c, branco, fio * forca * forca * 0.7);
	} else {
		// feixe da ult: miolo fino, reto e cheio; o brilho em volta vai até a beira que fere
		// nasce fino na boca e abre até a largura inteira em 2,4 m, igual à área que fere (skills_sirius.gd, ABRE_FEIXE)
		float abre = mix(0.16, 1.0, smoothstep(0.0, 1.0, clamp(m / 2.4, 0.0, 1.0)));
		float n = ch_ruido(vec2(m * 1.1 - TIME * 30.0, v * 1.5)) - 0.5;
		float beira = abs(v) / abre;
		float miolo = 1.0 - smoothstep(dados.w * 0.72, dados.w, beira + n * 0.07);
		float halo = pow(max(0.0, 1.0 - beira), 1.6) * 0.62;
		float borda = smoothstep(0.84, 0.92, beira) * (1.0 - smoothstep(0.96, 1.0, beira)) * 0.40;
		float fio = (1.0 - smoothstep(0.03, 0.09, zigue(m, v / abre, 0.7, 1.2, 0.3))) * 0.6;
		a = max(max(miolo, halo), max(borda, fio)) * step(beira, 1.0);
		c = mix(c, branco, max(smoothstep(0.35, 1.0, miolo) * 0.92, fio * 0.4));
		c = mix(c, ouro, fio * (1.0 - miolo) * 0.8);
	}
	if (dados.z < 1.5 || (dados.z > 3.5 && dados.z < 8.5) || dados.z > 9.5) {
		a *= forca;
	}
	if (a < 0.01) {
		discard;
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * tinta.a;
}
