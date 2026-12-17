shader_type spatial;
render_mode blend_mix, depth_draw_alpha_prepass, cull_disabled, diffuse_lambert, specular_disabled;

// Marca de chao rachado da parede do Atlas.
// A textura e editavel: alfa desenha a rachadura, azul guarda o veio ciano.
// progresso_surgir deforma as placas para cima ao surgir e volta ao sumir.
// alpha_fade apaga a marca no fim da parede, sem piscar nem sumir de uma vez.

uniform sampler2D textura_rachadura : source_color, filter_linear_mipmap, repeat_disable;
uniform float progresso_surgir : hint_range(0.0, 1.0) = 1.0;
uniform float alpha_fade : hint_range(0.0, 1.0) = 1.0;
uniform float altura_deformacao_m = 0.16;
uniform float placas_por_lado = 7.0;
uniform float brilho_ciano = 0.55;

float hash_placa(vec2 celula) {
	return fract(sin(dot(celula, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec2 centro = UV - vec2(0.5);
	float distancia = length(centro) * 2.0;
	float perto_do_pilar = smoothstep(1.0, 0.15, distancia);

	// Cada placa do chao levanta numa altura propria, como pedra empurrada
	// pelo pilar nascendo. A borda fica presa no chao para nao flutuar.
	vec2 celula = floor(UV * placas_por_lado);
	float sorteio = hash_placa(celula);
	float levantamento = (0.35 + 0.65 * sorteio) * perto_do_pilar;
	float pulso = sin(progresso_surgir * 3.14159) * 0.35;
	VERTEX.y += altura_deformacao_m * progresso_surgir * levantamento * (1.0 + pulso);

	// A rachadura abre empurrando a malha para fora do centro ao surgir.
	VERTEX.xz += centro * 0.10 * progresso_surgir * perto_do_pilar;
}

void fragment() {
	vec4 desenho = texture(textura_rachadura, UV);
	float veio = smoothstep(0.55, 1.0, desenho.b);
	ALBEDO = desenho.rgb;
	ALPHA = desenho.a * alpha_fade;
	EMISSION = vec3(0.10, 0.75, 0.95) * veio * brilho_ciano * alpha_fade;
	ROUGHNESS = 1.0;
}
