shader_type spatial;
// Chama solta (peça "chama_2d"): um tufo de línguas de fogo virado para a câmera, com a base presa embaixo.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chama_viva.gdshaderinc"

uniform vec4 cor : source_color = vec4(1.0, 0.27, 0.05, 1.0);
uniform vec4 nucleo : source_color = vec4(1.0, 0.74, 0.34, 1.0);
uniform float idade = 0.0;
uniform float opacidade = 1.0;
uniform float entra = 0.1;
uniform float sai = 0.6;
uniform float metros = 1.6;     // lado do quadro: as línguas têm sempre o mesmo tamanho no mundo
uniform float semente = 0.0;

void fragment() {
	float alto = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float m = clamp(metros, 0.9, 2.8);
	x += sin(alto * 4.0 - TIME * 5.0 + semente) * 0.12 * alto;    // a ponta balança
	vec2 p = vec2(x * m * 1.55 + semente, UV.y * m * 1.5 + TIME * 2.3);
	float n = cv_ruido(p) * 0.6 + cv_ruido(p * 2.3 + 5.0) * 0.4;
	float forca = smoothstep(0.0, max(entra, 0.001), idade) * (1.0 - smoothstep(sai, 1.0, idade));
	float base = 1.0 - smoothstep(0.02, 0.16, alto + (1.0 - x * x) * 0.10);
	float forma = n * 1.35 + 0.44 - alto * 1.02 - pow(abs(x), 2.0) * (0.95 + alto * 1.6) - base * 0.9 - (1.0 - forca) * 1.3;
	vec4 c = cv_tons(forma, cor.rgb, nucleo.rgb);
	ALBEDO = c.rgb;
	ALPHA = c.a * cor.a * opacidade * 0.96;
	if (ALPHA < 0.01) { discard; }
}
