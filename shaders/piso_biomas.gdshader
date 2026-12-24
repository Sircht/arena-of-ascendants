// CHÃO DA ARENA (arena3d/mapa_modular.gd): cinco pinturas (jardim, gelo, deserto, lava e pedra do
// centro/caminho) misturadas pelo mapa de biomas, com trilha gasta, manchas grandes de luz e sombra
// de contato vindas do mapa de pintura. As texturas saem de ferramentas/mapa/pintar_arena.py.
// Tintas e forças: data/mapas3d/biomas_piso.json (só pintura, nada aqui muda colisão).
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/zona_veu.gdshaderinc"

uniform sampler2D jardim : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gelo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D deserto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lava : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D biomas : filter_linear, repeat_disable;    // R jardim, G gelo, B deserto, A lava, resto centro
uniform sampler2D pintura : filter_linear, repeat_disable;   // R trilha, G mancha de luz, B sombra de contato
uniform float pulso = 0.6;      // brilho vivo da lava (F10)
uniform float cintila = 0.6;    // cintilar do gelo (F10)

uniform float ladrilho_m;       // metros que cada pintura cobre antes de repetir
uniform float ladrilho_centro_m;
uniform vec3 tinta_jardim;
uniform vec3 tinta_gelo;
uniform vec3 tinta_deserto;
uniform vec3 tinta_lava;
uniform vec3 tinta_centro;
uniform vec3 trilha_jardim;
uniform vec3 trilha_gelo;
uniform vec3 trilha_deserto;
uniform vec3 trilha_lava;
uniform float trilha_forca;
uniform vec3 cor_sombra;
uniform float sombra_forca;
uniform vec2 mancha_luz;        // brilho no escuro e no claro das manchas grandes
uniform vec3 cor_pe_relva;      // sombra fina onde o chão do bioma encontra a pedra
uniform vec3 brasa;             // cor do brilho das rachaduras de lava
uniform vec3 parede_alto;       // rocha dos degraus e da costa: tinta no topo e embaixo
uniform vec3 parede_fundo;

varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
}

// duas leituras da mesma pintura (a segunda girada e maior) trocadas por mancha: esconde a repetição.
// Fora da transição só uma das duas aparece, então só ela é lida (o chão cobre quase a tela toda).
// dx e dy vêm prontos porque dentro de um if a placa não calcula o mipmap direito.
const mat2 GIRO = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));

vec3 pinta(sampler2D t, vec2 p, vec2 dx, vec2 dy, float m) {
	vec3 a = vec3(0.0);
	vec3 b = vec3(0.0);
	if (m < 1.0) {
		a = textureGrad(t, p / ladrilho_m, dx / ladrilho_m, dy / ladrilho_m).rgb;
	}
	if (m > 0.0) {
		float l = ladrilho_m * 1.31;
		b = textureGrad(t, GIRO * p / l + 0.37, GIRO * dx / l, GIRO * dy / l).rgb;
	}
	return mix(a, b, m);
}

void fragment() {
	vec2 p = mundo.xz;
	vec2 dx = dFdx(p) * 0.7;   // 0.7 pega o mipmap um pouco mais nítido, sem custo
	vec2 dy = dFdy(p) * 0.7;
	vec4 b = texture(biomas, UV);
	vec3 q = texture(pintura, UV).rgb;
	float centro = max(0.0, 1.0 - b.r - b.g - b.b - b.a);
	float m = smoothstep(0.42, 0.58, 0.5 + 0.5 * sin(p.x * 0.21 + 1.7 * sin(p.y * 0.13)) * sin(p.y * 0.19 - 1.3 * sin(p.x * 0.11)));
	vec3 laje = textureGrad(pedra, p / ladrilho_centro_m, dx / ladrilho_centro_m, dy / ladrilho_centro_m).rgb;
	vec3 cor = laje * tinta_centro * centro;
	vec3 trilha = laje * tinta_centro * centro;
	vec3 brilho = vec3(0.0);
	float cheio = 1.0 - centro;
	float relva = 0.45 * centro;   // claridade do chão do bioma: a parte clara avança sobre a pedra do caminho
	if (b.r > 0.004) {
		vec3 g = pinta(jardim, p, dx, dy, m);
		relva += g.g * b.r;
		cor += g * tinta_jardim * b.r;
		trilha += laje * trilha_jardim * b.r;
	}
	if (b.g > 0.004) {
		vec3 g = pinta(gelo, p, dx, dy, m);
		relva += (g.g - 0.32) * b.g;
		cor += g * tinta_gelo * b.g;
		trilha += laje * trilha_gelo * b.g;
		brilho += b.g * cintila * 0.22 * smoothstep(0.80, 0.92, g.r) * pow(max(0.0, sin(1.4 * TIME + p.x * 1.7 + p.y * 2.3)), 14.0) * vec3(0.7, 0.9, 1.0);
	}
	if (b.b > 0.004) {
		vec3 g = pinta(deserto, p, dx, dy, m);
		relva += (g.g - 0.20) * b.b;
		cor += g * tinta_deserto * b.b;
		trilha += laje * trilha_deserto * b.b;
	}
	if (b.a > 0.004) {
		vec3 l = pinta(lava, p, dx, dy, m);
		relva += (l.g + 0.08) * b.a;
		cor += l * tinta_lava * b.a;
		trilha += laje * trilha_lava * b.a;
		brilho += b.a * (1.0 - 0.8 * q.r) * brasa * smoothstep(0.10, 0.55, l.r - l.b) * (0.8 + pulso * 0.35 * sin(TIME * 1.6 + p.x * 0.6 + p.y * 0.4));
	}
	// a trilha entra primeiro pelas partes claras da laje: a borda fica roída, não em faixa
	float gasto = smoothstep(0.30, 0.62, q.r * 0.86 + 0.28 * (dot(laje, vec3(0.333)) - 0.45));
	// a borda é recortada pelo chão do bioma: pedra inteira de um lado, tufo ou neve do outro, e um pé de sombra
	float corte = q.r * 0.90 + 0.42 * (laje.g - 0.55) - 0.55 * (relva - 0.45);
	gasto = mix(gasto, smoothstep(0.425, 0.475, corte), cheio);
	// a relva, a neve e a areia são uma camada em cima da pedra: beira clara no alto e sombra seca embaixo
	float pe = smoothstep(0.44, 0.47, corte) * (1.0 - smoothstep(0.49, 0.62, corte)) * cheio;
	float labio = smoothstep(0.31, 0.41, corte) * (1.0 - smoothstep(0.42, 0.45, corte)) * cheio;
	cor = mix(cor, trilha, gasto * mix(trilha_forca, 1.0, cheio));
	brilho *= 1.0 - gasto * cheio;
	cor *= mix(vec3(1.0), cor_pe_relva, pe) * (1.0 + 0.16 * labio);
	cor *= mix(mancha_luz.x, mancha_luz.y, q.g);
	cor *= mix(vec3(1.0), cor_sombra, q.b * sombra_forca);
	if (COLOR.r > 0.5) {
		// parede de degrau, canal ou costa
		vec2 w = vec2(abs(normal_mundo.x) > 0.5 ? mundo.z : mundo.x, mundo.y);
		vec3 rocha = texture(pedra, w / 5.0).rgb;
		cor = rocha * mix(parede_fundo, parede_alto, smoothstep(-3.5, 1.2, mundo.y)) * mix(vec3(1.0), cor * 2.0, 0.45);
		brilho = vec3(0.0);
	}
	zona_veu(p, cor, brilho);
	ALBEDO = cor;
	EMISSION = brilho;
	ROUGHNESS = 0.95;
}
