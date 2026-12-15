shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled, fog_disabled;

// Ceu misterioso abaixo da arena: abismo azul profundo e violeta, nevoa
// densa em camadas subindo ao redor da ilha. Arte em
// assets/arena3d/ceu_abaixo_arena.png (troque o arquivo mantendo o nome).
// Duas amostras da mesma arte deslizando em sentidos opostos dao o fog
// vivo sem custo. Numeros em data/ceu_arena.json.

uniform sampler2D arte : source_color, filter_linear_mipmap, repeat_disable;
uniform float deriva = 0.0022;
uniform float brilho = 1.05;
uniform float desvanecer_borda = 0.9;
uniform vec3 cor_horizonte : source_color = vec3(0.07, 0.06, 0.18);

void fragment() {
	vec2 uv = UV;
	// camada funda: deslize lento ida e volta, sem sair da arte
	uv.x += sin(TIME * deriva * 6.2831) * 0.014;
	uv.y += cos(TIME * deriva * 4.1) * 0.008;
	vec3 funda = texture(arte, clamp(uv, vec2(0.001), vec2(0.999))).rgb;
	// camada de nevoa por cima, maior e no sentido contrario: parallax
	vec2 uv2 = (UV - 0.5) * 0.72 + 0.5;
	uv2.x -= sin(TIME * deriva * 4.7 + 1.7) * 0.02;
	uv2.y -= cos(TIME * deriva * 3.3) * 0.012;
	vec3 nevoa = texture(arte, clamp(uv2, vec2(0.001), vec2(0.999))).rgb;
	vec3 cor = mix(funda, nevoa, 0.42) * brilho;
	// borda do plano some no abismo escuro, sem corte visivel
	float dist_centro = length(UV - vec2(0.5, 0.46)) * 2.0;
	float mistura = smoothstep(0.66, 1.02, dist_centro) * desvanecer_borda;
	cor = mix(cor, cor_horizonte, mistura);
	ALBEDO = cor;
}
