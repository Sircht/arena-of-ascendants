shader_type spatial;
// Corpo espectral do Raijin: uma camada só de transparência. A primeira passada (`fundo`) grava a profundidade sem cor;
// a segunda pinta por cima, então o lobo nunca mostra as próprias costelas e cada ponto da tela é pintado uma vez.
// PNGs em assets/sirius/pele: cor, brilho (o que acende) e solidez (branco aparece inteiro, preto some). Tons: data/skins_sirius.json.
render_mode blend_mix, depth_draw_always, cull_back, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform sampler2D cor : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D brilho : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D solidez : filter_linear_mipmap, repeat_disable;
uniform vec3 tom_contorno_cheio : source_color = vec3(1.0);
uniform vec3 tom_contorno_vazio : source_color = vec3(1.0);
uniform vec3 tom_luz_interna : source_color = vec3(0.0);
uniform vec3 tom_fio : source_color = vec3(1.0);
uniform bool fundo = false;
uniform float energia : hint_range(0.0, 1.0) = 1.0;   // cheio: juba inteira e raios fortes; vazio: apagado e se desfazendo
uniform float presenca : hint_range(0.0, 1.0) = 1.0;  // moita, invisível, nascer e sumir
uniform vec4 tinta : source_color = vec4(1.0, 1.0, 1.0, 0.0);   // piscar de dano, congelado

void fragment() {
	vec4 p = vec4(texture(cor, UV).rgb, texture(solidez, UV).r);
	float n = ch_ruido(UV * 90.0 + vec2(TIME * 0.35, -TIME * 0.5));
	// pelo e patas se desfazem em lascas quando a energia baixa
	if (p.a < 0.34 && n > p.a * 1.5 + 0.30 + energia * 0.75 || n > presenca * 1.4) {
		discard;
	}
	if (fundo) {
		ALBEDO = vec3(0.0);
		ALPHA = 0.0;
	} else {
		float beira = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
		vec3 e = texture(brilho, UV).rgb;
		float pulsa = 0.55 + 0.45 * sin(TIME * 5.0 + UV.y * 30.0 + UV.x * 17.0);
		// raios que correm por dentro do corpo, um clarão de cada vez
		vec2 q = UV * 26.0 + vec2(TIME * 0.7, sin(TIME * 0.9) * 0.6);
		float fio = 1.0 - smoothstep(0.0, 0.045, abs(ch_ruido(q * 0.7) - 0.5));
		fio *= smoothstep(0.52, 0.75, ch_ruido(vec2(floor(TIME * 7.0) * 3.7, UV.y * 7.0 + UV.x * 5.0)));
		fio *= (1.0 - smoothstep(0.75, 1.0, p.a)) * (0.35 + 0.65 * energia);
		vec3 frio = mix(tom_contorno_vazio, tom_contorno_cheio, smoothstep(0.05, 0.5, energia));
		// por dentro o azul fica fundo; a luz se junta na beira
		ALBEDO = mix(p.rgb * mix(0.30, 1.0, beira), tinta.rgb, tinta.a);
		ROUGHNESS = 0.42;
		SPECULAR = 0.25;
		EMISSION = tom_luz_interna * (1.0 - p.a * 0.8) + e * (0.30 + 0.55 * energia * pulsa) + tom_fio * fio * 1.6 + frio * beira * (0.50 + 0.70 * energia) + tinta.rgb * tinta.a * 0.5;
		float a = p.a * mix(0.62, 1.0, energia) + beira * 0.42 + fio * 0.5 + max(e.r, e.b) * 0.45;
		ALPHA = clamp(a, 0.0, 0.97) * presenca;
	}
}
