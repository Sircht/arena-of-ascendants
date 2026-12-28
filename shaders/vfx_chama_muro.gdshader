shader_type spatial;
// Parede de fogo em volta de um ponto (tipo "muro"): as línguas sobem do chão. UV.x dá a volta, UV.y 1 = chão.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chama_viva.gdshaderinc"

uniform vec4 cor : source_color = vec4(1.0, 0.27, 0.05, 1.0);
uniform vec4 nucleo : source_color = vec4(1.0, 0.74, 0.34, 1.0);
uniform float idade = 0.0;
uniform float opacidade = 1.0;
uniform float entra = 0.1;
uniform float sai = 0.5;
uniform float volta_m = 12.0;   // comprimento da volta em metros
uniform float alto_m = 1.2;
uniform float semente = 0.0;
uniform float aberta = 1.15;    // quanto as línguas deitam para fora, por metro de altura: vistas de cima viram coroa

void vertex() {
	float esc = max(0.01, length(MODEL_MATRIX[0].xyz));
	VERTEX.xz += normalize(VERTEX.xz) * (1.0 - UV.y) * alto_m * aberta / esc;
}

void fragment() {
	float alto = 1.0 - UV.y;
	float voltas = max(6.0, floor(volta_m * 1.15));
	vec2 p = vec2(UV.x * voltas, UV.y * alto_m * 1.15 + TIME * 2.6 + semente);
	float n = cv_ruido_volta(p, voltas) * 0.6 + cv_ruido_volta(vec2(p.x * 2.0, p.y * 2.3 + 5.0), voltas * 2.0) * 0.4;
	float forca = smoothstep(0.0, max(entra, 0.001), idade) * (1.0 - smoothstep(sai, 1.0, idade));
	// o pé é roído em tufos: sem isto a beira de baixo desenha um círculo certinho no chão
	float pe = cv_ruido_volta(vec2(UV.x * voltas * 2.0, TIME * 1.3 + semente), voltas * 2.0);
	float base = 1.0 - smoothstep(0.0, 0.10 + pe * 0.38, alto);
	float forma = n * 1.45 + 0.46 - base * 0.85 - alto * 1.12 - (1.0 - forca) * 1.2;
	vec4 c = cv_tons(forma, cor.rgb, nucleo.rgb);
	ALBEDO = c.rgb;
	ALPHA = c.a * cor.a * opacidade * 0.96;
	if (ALPHA < 0.01) { discard; }
}
