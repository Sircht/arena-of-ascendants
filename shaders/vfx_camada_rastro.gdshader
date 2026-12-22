shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
// Rastro preso a um osso (lâmina, punho, pé). UV.x: 0 cauda, 1 cabeça. UV.y: 0 base, 1 ponta.
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 nucleo : source_color = vec4(1.0);
uniform float cobre = 0.92;
uniform float opacidade = 1.0;
uniform float intensidade = 1.0;

void fragment() {
	float cauda = UV.x * UV.x;
	float perfil = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	float fio = smoothstep(0.55, 0.85, UV.y) * cauda;
	float a = clamp(perfil * cauda * cor.a * opacidade, 0.0, 1.0);
	ALBEDO = mix(cor.rgb, nucleo.rgb, fio) * intensidade * a;
	ALPHA = a * cobre;
}
