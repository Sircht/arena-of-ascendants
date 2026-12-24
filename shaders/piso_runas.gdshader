// CHÃO DAS ILHAS PARTIDAS (arena3d/mapa_runas.gd): grama nas ilhas das bases, pedra clara nas ilhas das
// runas, trilha gasta e sombra de contato vindas de assets/arena3d/runas/pintura_runas.png
// (ferramentas/mapa/pintar_runas.py). Só pintura: nada aqui muda colisão.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/zona_veu.gdshaderinc"

uniform sampler2D grama : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruina : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gelo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lava : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pintura : filter_linear, repeat_disable;   // R trilha, G mancha de luz, B sombra de contato
uniform vec2 tamanho_m = vec2(105.0, 93.0);
uniform vec3 tinta_grama = vec3(0.76, 0.70, 0.62);
uniform vec3 tinta_ruina = vec3(0.74, 0.68, 0.60);
uniform vec3 trilha_grama = vec3(0.62, 0.57, 0.49);
uniform vec3 trilha_ruina = vec3(0.90, 0.72, 0.55);
uniform vec3 parede_alto = vec3(0.86, 0.66, 0.54);
uniform vec3 parede_fundo = vec3(0.24, 0.20, 0.36);

varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
}

// duas leituras da mesma pintura trocadas por mancha: esconde a repetição
vec3 pinta(sampler2D t, vec2 p, float m) {
	vec2 b = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 11.8 + 0.37;
	return mix(texture(t, p / 9.0).rgb, texture(t, b).rgb, m);
}

void fragment() {
	// COLOR.r = 1 no penhasco; COLOR.g = 1 nas ilhas de pedra;
	// COLOR.b = 0,5 gelo e 1 lava
	float frio = step(0.25, COLOR.b) * step(COLOR.b, 0.75);
	float quente = step(0.75, COLOR.b);
	vec2 p = mundo.xz;
	vec3 cor;
	if (COLOR.r > 0.5) {
		vec3 n = abs(normalize(normal_mundo));
		vec3 rx = texture(pedra, mundo.zy / 6.0).rgb;
		vec3 rz = texture(pedra, mundo.xy / 6.0).rgb;
		cor = mix(rz, rx, smoothstep(0.35, 0.65, n.x / max(0.001, n.x + n.z)));
		vec3 alto = mix(vec3(0.70, 0.62, 0.52), parede_alto, COLOR.g);
		alto = mix(alto, vec3(0.66, 0.80, 1.02), frio);
		alto = mix(alto, vec3(0.52, 0.42, 0.56), quente);
		cor *= mix(parede_fundo, alto, smoothstep(-8.0, 0.4, mundo.y));
		// lábio: a borda de cima pega luz, e a grama escorre um palmo
		float labio = smoothstep(-0.55, -0.05, mundo.y);
		cor = mix(cor, mix(vec3(0.33, 0.46, 0.20), mix(mix(vec3(0.95, 0.80, 0.58), vec3(0.86, 0.94, 1.0), frio), vec3(0.30, 0.22, 0.32), quente), COLOR.g), labio * 0.75);
	} else {
		vec3 q = texture(pintura, p / tamanho_m + 0.5).rgb;
		float m = smoothstep(0.42, 0.58, 0.5 + 0.5 * sin(p.x * 0.21 + 1.7 * sin(p.y * 0.13)) * sin(p.y * 0.19 - 1.3 * sin(p.x * 0.11)));
		vec3 laje = texture(pedra, p / 7.0).rgb;
		cor = mix(pinta(grama, p, m) * tinta_grama, pinta(ruina, p, m) * tinta_ruina, COLOR.g);
		cor = mix(cor, pinta(gelo, p, m) * vec3(0.62, 0.64, 0.68), frio);
		vec3 magma = pinta(lava, p, m) * vec3(0.82, 0.74, 0.72);
		cor = mix(cor, magma, quente);
		vec3 trilha = laje * mix(trilha_grama, trilha_ruina, COLOR.g);
		trilha = mix(trilha, laje * vec3(0.68, 0.74, 0.84), frio);
		trilha = mix(trilha, laje * vec3(0.58, 0.50, 0.53), quente);
		float gasto = smoothstep(0.30, 0.62, q.r * 0.86 + 0.28 * (dot(laje, vec3(0.333)) - 0.45));
		cor = mix(cor, trilha, gasto * 0.82);
		cor *= mix(0.85, 1.14, q.g);
		cor *= mix(vec3(1.0), vec3(0.42, 0.36, 0.50), q.b * 0.75);
	}
	vec3 brilho = vec3(0.0);
	if (COLOR.r < 0.5 && quente > 0.5) {
		// as rachaduras de lava respiram
		float fogo = smoothstep(0.25, 0.6, cor.r - cor.b);
		brilho += cor * fogo * (0.9 + 0.35 * sin(TIME * 1.4 + p.x * 0.6 + p.y * 0.4));
	}
	zona_veu(p, cor, brilho);
	ALBEDO = cor;
	EMISSION = brilho;
	ROUGHNESS = 0.95;
}
