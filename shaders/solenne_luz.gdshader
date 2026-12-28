shader_type spatial;
// Luz da Solenne deitada no chão. modo 0 = luz do frasco quebrado: mancha de beira roída com cacos de vidro acesos.
// modo 1 = mira do Nascer do Sol enchendo: feixes que abrem da boca da arma. Três tons com corte seco, nada de aro.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform int modo = 0;
uniform vec3 fundo : source_color = vec3(0.10, 0.46, 0.34);     // tom de baixo
uniform vec3 cor : source_color = vec3(0.40, 0.97, 0.70);       // tom do meio
uniform vec3 nucleo : source_color = vec3(1.0, 0.97, 0.80);     // tom de cima
uniform float forca : hint_range(0.0, 1.0) = 0.0;               // aparece e some
uniform float raio_m = 3.5;
uniform float meio_arco = 0.61;                                 // modo 1: metade da abertura, em radianos
uniform float clarao : hint_range(0.0, 1.0) = 0.0;               // modo 1: o tiro saiu, tudo aceso e varrendo para fora
uniform float semente = 0.0;

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float d = length(q);
	float a = atan(q.y, q.x);
	if (modo == 0) {
		vec2 p = q * raio_m + semente;
		float n = ch_ruido(p * 1.1) * 0.6 + ch_ruido(p * 2.7) * 0.4;
		float forma = 1.0 - d - (1.0 - forca) * 1.1 + (n - 0.5) * 0.34;      // positivo = dentro da mancha
		if (forma < 0.03) { discard; }
		float onda = ch_ruido(p * 0.9 + vec2(TIME * 0.35, -TIME * 0.28)) * 0.6 + ch_ruido(p * 2.2 - vec2(TIME * 0.5, 0.0)) * 0.4;
		float junta = ch_rachadura(p * 1.35);
		float caco = ch_sorte(floor(p * 1.35)).y;
		float brilho = pow(max(0.0, sin(TIME * 1.6 + caco * 40.0 + d * 5.0)), 6.0);
		float tom = 0.30 + forma * 0.55 + (onda - 0.5) * 0.9;
		vec3 c = mix(fundo, cor, step(0.46, tom));
		c = mix(c, nucleo, step(0.80, tom) * 0.75);
		float risca = smoothstep(0.045, 0.01, junta) * step(0.12, forma);                // emendas acesas do vidro
		c = mix(c, nucleo, risca * 0.5);
		c = mix(c, nucleo, step(0.72, caco) * brilho * step(0.10, junta) * 0.8);        // um caco pisca de cada vez
		float beira = step(forma, 0.085);                                               // fio de luz na beira roída
		ALBEDO = mix(c, nucleo, beira * 0.6);
		ALPHA = clamp(0.34 + step(0.46, tom) * 0.14 + risca * 0.15 + beira * 0.4 + step(0.72, caco) * brilho * 0.3, 0.0, 0.88);
	} else {
		float dentro = meio_arco - abs(a);
		float n = ch_ruido(vec2(a * 9.0 + semente, d * 3.0 - TIME * 3.0));
		if (dentro < 0.0 || d > 0.97 + (n - 0.5) * 0.08 || d < 0.10) { discard; }
		float feixe = abs(fract(a / meio_arco * 3.5 + 0.5) - 0.5) * 2.0;               // sete feixes, como o sol da capa
		float cheio = step(d, 0.10 + forca * 0.90 + (n - 0.5) * 0.10);
		float raio = step(feixe * 0.9 + (n - 0.5) * 0.25, 0.52);
		float lado = step(dentro * d * raio_m, 0.07);
		vec3 c = mix(fundo, cor, raio);
		c = mix(c, nucleo, cheio * step(feixe + (n - 0.5) * 0.35, 0.05 + forca * 0.10));    // só o miolo de cada feixe fica branco
		ALBEDO = mix(c, nucleo, lado * 0.7);
		ALPHA = clamp(0.13 + cheio * (0.16 + raio * 0.26) + lado * 0.6, 0.0, 0.85) * smoothstep(0.0, 0.08, forca);
		if (clarao > 0.0) {
			float varre = 1.25 * (1.0 - clarao * clarao);                               // a cauda da luz corre da arma para fora
			float f = step(varre - 0.25 + (n - 0.5) * 0.35, d) * step(feixe * 0.95 + (n - 0.5) * 0.45, 0.30 + clarao * 0.62);
			ALBEDO = mix(cor, nucleo, step(feixe + (n - 0.5) * 0.5, clarao * 0.38));
			ALPHA = f * 0.92;
		}
	}
	if (ALPHA < 0.01) { discard; }
}
