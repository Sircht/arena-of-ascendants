shader_type spatial;
// Mancha no chão (forma "chao"). O traço usa o lugar no mundo: não estica nem gira com o efeito.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform vec4 cor : source_color = vec4(0.86, 0.10, 0.03, 1.0);
uniform vec4 nucleo : source_color = vec4(1.0, 0.62, 0.20, 1.0);
uniform float idade = 0.0;
uniform float opacidade = 1.0;
uniform float entra = 0.1;
uniform float sai = 0.5;
uniform float terra = 1.0;      // 1 = pedra rachada; 0 = energia que escorre pelo chão, sem marcar a pedra
uniform float abre = 0.35;      // fração da vida até chegar na beira. 0 = já nasce inteira
uniform float quente = 1.0;     // brilho das rachaduras
uniform float raio_m = 2.0;
uniform float limite = 0.0;     // área que fica: a beira de verdade acende, roída, sem fio em volta
uniform float aviso = 0.0;      // golpe que vai cair: a área inteira já aparece fraca enquanto as rachaduras avançam
uniform float miolo = 1.0;      // 0 = só a beira (o chão desta área já tem desenho próprio)

varying vec2 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	if (d > 1.0) { discard; }
	float n = ch_ruido(lugar * 2.6) * 0.65 + ch_ruido(lugar * 6.5) * 0.35;
	float chega = abre > 0.001 ? 1.0 - pow(1.0 - clamp(idade / abre, 0.0, 1.0), 2.0) : 1.0;
	float some = smoothstep(sai, 1.0, idade);
	float vivo = smoothstep(0.0, max(entra, 0.001), idade + 0.001) * (1.0 - some);
	float perto = (chega * 1.02 - d) * min(raio_m, 3.0);     // metros até a beira que avança
	vec3 c;
	float a;
	if (terra > 0.5) {
		float corpo = perto - n * 0.42 - some * 0.5;
		float forma = smoothstep(0.0, 0.05, corpo);
		float r = ch_rachadura(lugar * 1.7 + n * 0.45);
		float calor = quente * (1.0 - smoothstep(0.35, 1.0, idade) * (1.0 - limite)) * (0.85 + 0.15 * sin(TIME * 5.0 + n * 14.0));
		// longe do golpe as rachaduras são poucas e finas
		float longe = mix(smoothstep(0.25, 1.0, d), smoothstep(0.0, 0.8, 1.0 - d) * 0.5, limite);
		float fenda = 1.0 - smoothstep(0.03, 0.05 + 0.13 * calor * (1.0 - longe * 0.6), r + (1.0 - smoothstep(0.30, 0.52, n)) * 0.16);   // umas largas, outras nem abrem
		float beira = (1.0 - smoothstep(0.02, 0.12 + 0.10 * limite, corpo)) * calor;
		vec3 cinza = mix(vec3(0.05, 0.035, 0.045), cor.rgb * 0.10, 0.45);
		c = mix(cinza, cor.rgb, clamp(max(fenda, beira) * (0.35 + calor), 0.0, 1.0));
		c = mix(c, mix(nucleo.rgb, cor.rgb, 0.35), (1.0 - smoothstep(0.0, 0.07, r)) * smoothstep(0.35, 0.8, calor) * (1.0 - longe * 0.7));
		float pedra = mix(0.62, 0.34, max(limite, aviso)) * (1.0 - longe * 0.35);
		a = forma * max(pedra, clamp(max(fenda, beira), 0.0, 1.0) * 0.92) * (1.0 - some);
	} else {
		// energia: línguas compridas correndo para fora, em três tons. O centro esvazia e elas se rasgam
		float m = max(14.0, floor(raio_m * 11.0));
		float ang = atan(q.y, q.x) * 0.159155;
		float corre = d * raio_m * 0.42 - idade * 1.4;
		float raia = ch_volta(vec2(ang * m + n * 0.7, corre), m) * 0.62 + ch_volta(vec2(ang * m * 2.0 + n, corre * 1.8 + 3.0), m * 2.0) * 0.38;
		float vazio = 1.0 - smoothstep(chega * 0.18, chega * 0.85, d);
		float ponta = 1.0 - smoothstep(0.0, 0.75 + raia * 0.6, perto);
		float corpo = raia - 0.47 - vazio * 0.42 - ponta * 0.30 - some * 0.35 - idade * 0.06;
		c = mix(cor.rgb * cor.rgb * 0.8, cor.rgb, smoothstep(0.03, 0.09, corpo));
		c = mix(c, nucleo.rgb, smoothstep(0.17, 0.25, corpo));
		a = smoothstep(0.0, 0.035, corpo) * 0.9;
	}
	if (aviso > 0.0) {
		float toda = (1.0 - d) * min(raio_m, 3.0) - n * 0.34;
		float fraca = smoothstep(0.0, 0.05, toda) * (0.20 + 0.45 * (1.0 - smoothstep(0.0, 0.55, toda)) * smoothstep(0.30, 0.62, n)) * aviso;
		c = mix(cor.rgb, c, clamp(a / max(0.001, max(a, fraca)), 0.0, 1.0));
		a = max(a, fraca);
	}
	if (miolo < 1.0) {
		a *= mix(1.0 - smoothstep(0.10, 0.34, (1.0 - d) * min(raio_m, 3.0) - n * 0.42), 1.0, miolo);
	}
	ALBEDO = c;
	ALPHA = a * cor.a * opacidade * vivo;
	if (ALPHA < 0.01) { discard; }
}
