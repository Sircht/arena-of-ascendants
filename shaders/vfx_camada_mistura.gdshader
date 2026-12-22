shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/vfx_camada.gdshaderinc"

void fragment() {
	vec4 c = camada(UV, COLOR);
	if (c.a < 0.004) { discard; }
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
