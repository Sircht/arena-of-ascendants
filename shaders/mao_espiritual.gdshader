shader_type spatial;
// Mão espiritual do Daiken: energia pintada em três valores (miolo fundo, corpo azul, borda clara),
// que nasce transparente no antebraço (UV.y 0) e fica cheia na mão (UV.y 1). Não recebe luz: lê igual em todo mapa.
// Usado pelo material "Espirito" do GLB, ligado em data/herois_3d.json (daiken.materiais_shader).
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;

uniform vec3 cor_funda : source_color = vec3(0.01, 0.13, 0.52);
uniform vec3 cor_corpo : source_color = vec3(0.03, 0.46, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.62, 0.95, 1.0);
uniform float opacidade : hint_range(0.0, 1.0) = 0.84;
uniform float velocidade = 1.6;

void fragment() {
	float borda = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// veios de energia subindo do antebraço para os dedos
	float onda = sin(UV.x * 18.0 + sin(UV.y * 9.0 - TIME * velocidade * 3.0) * 2.0) * 0.5 + 0.5;
	float corre = sin(UV.y * 22.0 - TIME * velocidade * 6.0 + UV.x * 6.0) * 0.5 + 0.5;
	float veio = smoothstep(0.72, 0.80, onda * 0.6 + corre * 0.4);
	vec3 c = mix(cor_funda, cor_corpo, smoothstep(0.02, 0.38, borda));
	c = mix(c, cor_borda, smoothstep(0.52, 0.66, borda));
	c = mix(c, mix(cor_corpo, cor_borda, 0.55), veio * 0.55);
	// começo da manga rasgado como chama, sem anel duro no antebraço
	float rasgo = UV.y * 3.2 - 0.12 - 0.34 * (sin(UV.x * 25.0 + TIME * 5.0) * 0.5 + 0.5);
	ALBEDO = c;
	ALPHA = opacidade * smoothstep(0.0, 0.16, rasgo);
}
