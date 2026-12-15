shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled, fog_disabled;

// Ceu abaixo da arena: arte aprovada em assets/arena3d/ceu_abaixo_arena.png
// (troque o arquivo mantendo o nome). Deriva lenta no UV e borda que some
// no horizonte dourado, para o plano nao mostrar corte. Numeros em
// data/ceu_arena.json.

uniform sampler2D arte : source_color, filter_linear_mipmap, repeat_disable;
uniform float deriva = 0.0016;
uniform float brilho = 1.0;
uniform float desvanecer_borda = 0.85;
uniform vec3 cor_horizonte : source_color = vec3(0.98, 0.76, 0.45);

void fragment() {
	vec2 uv = UV;
	// deslize bem lento, ida e volta, sem sair da arte
	uv.x += sin(TIME * deriva * 6.2831) * 0.012;
	uv.y += cos(TIME * deriva * 4.1) * 0.006;
	vec3 cor = texture(arte, clamp(uv, vec2(0.001), vec2(0.999))).rgb * brilho;
	// borda do plano funde no horizonte (longe, ao norte, some mais)
	float dist_centro = length(UV - vec2(0.5, 0.42)) * 2.0;
	float mistura = smoothstep(0.72, 1.05, dist_centro) * desvanecer_borda;
	cor = mix(cor, cor_horizonte, mistura);
	ALBEDO = cor;
}
