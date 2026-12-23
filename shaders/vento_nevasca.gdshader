shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Faixa de vento e neve que gira em volta da ult do Boreas (malha: cilindro sem tampas).
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float tempo = 0.0;
uniform float velocidade = 0.6;
uniform float forca = 1.0;
uniform float semente = 0.0;
uniform vec3 cor : source_color = vec3(0.80, 0.95, 1.0);

void fragment() {
	float n = texture(ruido, vec2(UV.x * 2.0 + tempo * velocidade + semente, UV.y * 0.22 + semente)).r;
	float fio = 0.5 + 0.5 * sin((UV.y * 4.0 + n * 3.0) * TAU);
	float faixa = smoothstep(0.50, 0.68, n) * mix(0.55, 1.0, fio);
	float alto = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.6, 1.0, UV.y));
	ALBEDO = cor;
	ALPHA = clamp(faixa * alto * forca, 0.0, 0.85);
}
