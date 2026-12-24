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
// penhasco: as mesmas cores e a mesma pincelada das pedras soltas (PALETA em ferramentas/blender/props_biomas.py)
uniform sampler2DArray pinceladas : filter_linear_mipmap, repeat_enable;
const vec3 pedra_escura[4] = { vec3(0.144, 0.109, 0.067), vec3(0.254, 0.122, 0.054), vec3(0.112, 0.147, 0.231), vec3(0.044, 0.036, 0.044) };   // grama, ruína, gelo, lava
const vec3 pedra_clara[4] = { vec3(0.485, 0.366, 0.202), vec3(0.624, 0.381, 0.184), vec3(0.381, 0.462, 0.578), vec3(0.175, 0.144, 0.156) };
uniform vec3 nevoa : source_color = vec3(0.37, 0.44, 0.68);   // para onde o penhasco some
uniform vec2 nevoa_m = vec2(-3.5, -11.0);

varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
}

const float LADRILHO_M = 9.0;       // metros que cada pintura cobre antes de repetir
const mat2 GIRO = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));

// duas leituras da mesma pintura trocadas por mancha: esconde a repetição. Fora da troca só uma é lida.
vec3 pinta(sampler2D t, vec2 p, vec2 dx, vec2 dy, float m) {
	vec3 a = vec3(0.0);
	vec3 b = vec3(0.0);
	if (m < 1.0) {
		a = textureGrad(t, p / LADRILHO_M, dx / LADRILHO_M, dy / LADRILHO_M).rgb;
	}
	if (m > 0.0) {
		float l = LADRILHO_M * 1.31;
		b = textureGrad(t, GIRO * p / l + 0.37, GIRO * dx / l, GIRO * dy / l).rgb;
	}
	return mix(a, b, m);
}

void fragment() {
	// COLOR.r vai de 0 no chão a 1 na pedra do penhasco; COLOR.g = 1 nas ilhas de pedra;
	// COLOR.b = 0,5 gelo e 1 lava
	float frio = step(0.25, COLOR.b) * step(COLOR.b, 0.75);
	float quente = step(0.75, COLOR.b);
	vec2 p = mundo.xz;
	vec3 mx = dFdx(mundo);
	vec3 my = dFdy(mundo);
	vec2 dx = mx.xz;
	vec2 dy = my.xz;
	vec3 cor = vec3(0.0);
	// o chão acaba em línguas, não numa linha reta
	float lingua = sin(p.x * 2.3 + 1.6 * sin(p.y * 1.1)) * sin(p.y * 2.1 - 1.4 * sin(p.x * 1.3));
	float rocha = COLOR.r < 0.01 ? 0.0 : smoothstep(0.42, 0.50, COLOR.r + 0.26 * lingua);
	if (rocha < 0.99) {
		vec3 q = texture(pintura, p / tamanho_m + 0.5).rgb;
		float m = smoothstep(0.42, 0.58, 0.5 + 0.5 * sin(p.x * 0.21 + 1.7 * sin(p.y * 0.13)) * sin(p.y * 0.19 - 1.3 * sin(p.x * 0.11)));
		vec3 laje = textureGrad(pedra, p / 7.0, dx / 7.0, dy / 7.0).rgb;
		// cada ilha lê só a pintura dela
		if (quente > 0.5) {
			cor = pinta(lava, p, dx, dy, m) * vec3(0.82, 0.74, 0.72);
		} else if (frio > 0.5) {
			cor = pinta(gelo, p, dx, dy, m) * vec3(0.62, 0.64, 0.68);
		} else if (COLOR.g > 0.5) {
			cor = pinta(ruina, p, dx, dy, m) * tinta_ruina;
		} else {
			cor = pinta(grama, p, dx, dy, m) * tinta_grama;
		}
		vec3 trilha = laje * mix(trilha_grama, trilha_ruina, COLOR.g);
		trilha = mix(trilha, laje * vec3(0.68, 0.74, 0.84), frio);
		trilha = mix(trilha, laje * vec3(0.58, 0.50, 0.53), quente);
		float gasto = smoothstep(0.30, 0.62, q.r * 0.86 + 0.28 * (dot(laje, vec3(0.333)) - 0.45));
		cor = mix(cor, trilha, gasto * 0.82);
		cor *= mix(0.85, 1.14, q.g);
		cor *= mix(vec3(1.0), vec3(0.42, 0.36, 0.50), q.b * 0.75);
		cor *= mix(1.0, 0.72, smoothstep(-0.02, -0.75, mundo.y));   // dobra da beirada
	}
	if (rocha > 0.01) {
		int b = quente > 0.5 ? 3 : (frio > 0.5 ? 2 : (COLOR.g > 0.5 ? 1 : 0));
		vec3 n = normalize(normal_mundo);
		vec3 pp = mundo * 0.38;
		float lado = abs(n.x) / max(0.001, abs(n.x) + abs(n.z));
		float tinta = lado > 0.5 ? textureGrad(pinceladas, vec3(pp.zy, 0.0), mx.zy * 0.38, my.zy * 0.38).r
			: textureGrad(pinceladas, vec3(pp.xy, 0.0), mx.xy * 0.38, my.xy * 0.38).r;
		float camada = floor(mundo.y * 1.15 + 0.5 * lingua * 0.4);
		float faixa = fract(sin(camada * 12.99) * 43758.5);          // camadas de rocha
		float cima = max(0.0, n.y);
		vec3 r = mix(pedra_escura[b], pedra_clara[b], clamp(0.34 + 0.30 * faixa + 0.55 * cima - 0.10 * n.x, 0.0, 1.0));
		r = mix(vec3(dot(r, vec3(0.3, 0.59, 0.11))), r, 0.80);
		r *= mix(0.74, 1.26, tinta) * 1.12;
		r *= mix(1.0, 0.62, smoothstep(-0.9, -0.5, mundo.y) * (1.0 - cima));      // sombra debaixo da grama
		r = mix(r, nevoa, smoothstep(nevoa_m.x, nevoa_m.y, mundo.y) * 0.9);
		cor = mix(cor, r, rocha);
	}
	vec3 brilho = vec3(0.0);
	if (rocha < 0.5 && quente > 0.5) {
		// as rachaduras de lava respiram
		float fogo = smoothstep(0.25, 0.6, cor.r - cor.b);
		brilho += cor * fogo * (1.0 - rocha) * (0.9 + 0.35 * sin(TIME * 1.4 + p.x * 0.6 + p.y * 0.4));
	}
	zona_veu(p, cor, brilho);
	ALBEDO = cor;
	EMISSION = brilho;
	ROUGHNESS = 0.95;
}
