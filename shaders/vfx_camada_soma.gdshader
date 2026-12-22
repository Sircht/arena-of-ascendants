shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/vfx_camada.gdshaderinc"
// Soma pura virava branco no chão claro (Dojo, gelo, areia). Aqui a camada cobre parte do fundo
// com a própria cor e soma o resto: cobre 0 = só luz, 1 = tinta cheia.
uniform float cobre = 0.92;

void fragment() {
	vec4 c = camada(UV, COLOR);
	if (c.a < 0.004) { discard; }
	ALBEDO = c.rgb * c.a;
	ALPHA = c.a * cobre;
}
