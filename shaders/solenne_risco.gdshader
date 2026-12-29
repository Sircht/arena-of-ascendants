shader_type spatial;
// Rastro de tiro da Solenne: fita que afina na cauda (UV.x 0) e termina cheia na ponta (UV.x 1).
// No Q da skin Arauto da Fênix (fogo = 1) o raio nasce e some em dissolve de borda queimando:
// a forma dura é comida por uma frente irregular de ruído, com beira laranja e branco quente,
// faixa de cinza atrás da beira e brasas, igual ao fade da ult dela. O centro fica legível.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform vec3 cor : source_color = vec3(1.0, 0.66, 0.16);
uniform vec3 cor_skin : source_color = vec3(1.0, 0.35, 0.08);
uniform vec3 beira : source_color = vec3(0.40, 0.97, 0.70);
uniform vec3 nucleo : source_color = vec3(1.0, 0.98, 0.86);
uniform vec3 fundo : source_color = vec3(0.54, 0.08, 0.03);   // vermelho escuro da beira queimada, só no modo fogo
uniform vec3 cinza : source_color = vec3(0.16, 0.09, 0.06);   // cinza atrás da beira queimando, só no dissolve
uniform float fogo : hint_range(0.0, 1.0) = 0.0;              // 1 = raio do Q da skin Arauto da Fênix
uniform float some : hint_range(0.0, 1.0) = 0.0;      // o raio do Q se desmancha depois de passar
uniform float nasce : hint_range(0.0, 1.0) = 1.0;     // 0 a 1 enquanto o raio do Q em fogo aparece queimando
uniform float dissolve : hint_range(0.0, 2.0) = 0.0;  // força do dissolve queimando, 0 = forma de sempre
uniform float borda_queimando : hint_range(0.01, 0.5) = 0.16; // largura da beira acesa e da faixa de cinza
uniform float comprido = 1.0;                          // metros, para o ruído não esticar

void fragment() {
	float t = UV.x;
	float v = abs(UV.y - 0.5) * 2.0;
	float n = ch_ruido(vec2(t * comprido * 2.6 - TIME * 9.0, UV.y * 3.0));
	float larga = pow(t, 0.7) * smoothstep(1.0, 0.94, t) * (1.0 - some * (1.0 - fogo * 0.55)) * (0.72 + n * 0.45);
	if (fogo > 0.5) {
		// silhueta irregular: a largura ondula com ruído fino, sem lateral reta de cone
		larga *= 0.62 + ch_ruido(vec2(t * comprido * 3.7 - TIME * 5.0, UV.y * 5.0)) * 0.85;
	}
	float f = 1.0 - v / max(larga, 0.001);
	if (f < 0.0 || (fogo < 0.5 && n < some * 0.8)) { discard; }
	if (fogo > 0.5) {
		// dissolve queimando: campo de ruído em duas escalas, o centro (f alto) sobrevive por último
		float campo = ch_ruido(vec2(t * comprido * 2.8 - TIME * 3.5, UV.y * 4.5)) * 0.62
			+ ch_ruido(vec2(t * comprido * 6.5 - TIME * 6.0, UV.y * 9.0)) * 0.38;
		float valor = campo * 0.72 + f * 0.48 - (1.0 - f) * 0.25
			- smoothstep(0.92, 1.0, t) * 0.22 - smoothstep(0.12, 0.0, t) * 0.18;
		// frente da queima: avança ao nascer (nasce 0 para 1 revela) e ao sumir (some 0 para 1 consome)
		float frente = max(max(some * 0.95, (1.0 - nasce) * 0.50), 0.12) * dissolve;
		float dist = valor - frente;
		if (dist < 0.0) { discard; }
		// fogo de verdade sem corte seco: beira vermelha escura, língua laranja, miolo branco quente
		float lingua = ch_ruido(vec2(t * comprido * 1.7 - TIME * 7.0, UV.y * 2.0));
		float calor = clamp(f * 0.85 + (lingua - 0.5) * 0.45 + t * 0.18, 0.0, 1.0);
		vec3 c = mix(fundo, beira, smoothstep(0.10, 0.32, calor));
		c = mix(c, cor, smoothstep(0.34, 0.58, calor));
		c = mix(c, nucleo, smoothstep(0.62, 0.85, calor));
		// beira queimando: brilho laranja e branco quente colado na frente, cinza logo atrás dela
		float queima = 1.0 - smoothstep(0.0, borda_queimando, dist);
		float faixa_cinza = smoothstep(borda_queimando * 0.35, borda_queimando * 0.80, dist)
			* (1.0 - smoothstep(borda_queimando * 0.80, borda_queimando * 1.70, dist));
		c = mix(c, cinza, faixa_cinza * 0.85);
		c = mix(c, mix(beira, nucleo, queima), queima * queima * 0.92);
		// brasas correndo no raio, mais fortes perto da beira que está queimando
		vec2 g = vec2(t * comprido * 2.2 - TIME * 6.0, UV.y * 3.0);
		vec2 s = ch_sorte(floor(g));
		float brasa = step(length((fract(g) - 0.25 - s * 0.5) * vec2(0.7, 1.0)), 0.10) * step(0.62, s.x) * step(0.25, f);
		brasa = max(brasa, step(length((fract(g * 1.7) - 0.25 - s * 0.5) * vec2(0.7, 1.0)), 0.08) * queima * step(0.45, s.y));
		ALBEDO = mix(c, nucleo, brasa) * COLOR.rgb;
		ALPHA = (0.45 + 0.50 * smoothstep(0.0, 0.45, f)) * smoothstep(0.0, 0.05, dist + 0.02);
	} else {
		vec3 miolo = mix(cor_skin, cor, COLOR.a);      // alfa 0 na cor da instância = tiro com a cor da skin
		vec3 c = mix(beira, miolo, step(0.22, f));
		ALBEDO = mix(c, nucleo, step(0.56, f)) * COLOR.rgb;
		ALPHA = 0.55 + step(0.22, f) * 0.4;
	}
}
