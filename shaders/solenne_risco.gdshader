shader_type spatial;
// Rastro de tiro da Solenne: fita que afina na cauda (UV.x 0) e termina cheia na ponta (UV.x 1).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform vec3 cor : source_color = vec3(1.0, 0.66, 0.16);
uniform vec3 cor_skin : source_color = vec3(1.0, 0.35, 0.08);
uniform vec3 beira : source_color = vec3(0.40, 0.97, 0.70);
uniform vec3 nucleo : source_color = vec3(1.0, 0.98, 0.86);
uniform vec3 fundo : source_color = vec3(0.54, 0.08, 0.03);   // vermelho escuro da beira queimada, só no modo fogo
uniform float fogo : hint_range(0.0, 1.0) = 0.0;              // 1 = raio do Q da skin Arauto da Fênix
uniform float some : hint_range(0.0, 1.0) = 0.0;      // o raio do Q se desmancha depois de passar
uniform float comprido = 1.0;                          // metros, para o ruído não esticar

void fragment() {
	float t = UV.x;
	float v = abs(UV.y - 0.5) * 2.0;
	float n = ch_ruido(vec2(t * comprido * 2.6 - TIME * 9.0, UV.y * 3.0));
	float larga = pow(t, 0.7) * smoothstep(1.0, 0.94, t) * (1.0 - some) * (0.72 + n * 0.45);
	float f = 1.0 - v / max(larga, 0.001);
	if (f < 0.0 || n < some * 0.8) { discard; }
	if (fogo > 0.5) {
		// fogo de verdade em corte seco: beira vermelha escura, língua laranja, miolo branco quente e brasas correndo
		float lingua = ch_ruido(vec2(t * comprido * 1.7 - TIME * 7.0, UV.y * 2.0));
		float calor = clamp(f * 0.85 + (lingua - 0.5) * 0.45 + t * 0.18, 0.0, 1.0);
		vec3 c = mix(fundo, beira, step(0.18, calor));
		c = mix(c, cor, step(0.42, calor));
		c = mix(c, nucleo, step(0.68, calor));
		vec2 g = vec2(t * comprido * 2.2 - TIME * 6.0, UV.y * 3.0);
		vec2 s = ch_sorte(floor(g));
		float brasa = step(length((fract(g) - 0.25 - s * 0.5) * vec2(0.7, 1.0)), 0.10) * step(0.62, s.x) * step(0.25, f);
		ALBEDO = mix(c, nucleo, brasa) * COLOR.rgb;
		ALPHA = 0.62 + step(0.22, f) * 0.33;
	} else {
		vec3 miolo = mix(cor_skin, cor, COLOR.a);      // alfa 0 na cor da instância = tiro com a cor da skin
		vec3 c = mix(beira, miolo, step(0.22, f));
		ALBEDO = mix(c, nucleo, step(0.56, f)) * COLOR.rgb;
		ALPHA = 0.55 + step(0.22, f) * 0.4;
	}
}
