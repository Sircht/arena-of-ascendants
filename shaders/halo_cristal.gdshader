// HALO DOS CRISTAIS (arena3d/props_biomas.gd): luz pintada em volta do cristal, um plano virado para a câmera.
// Faz o papel do bloom só onde interessa: o bloom de tela acenderia junto a neve e a areia clara.
// Todos os halos do mapa saem num desenho só, sem textura. Cor e força: HALO em props_biomas.gd.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

varying flat vec4 tom;

void vertex() {
	tom = COLOR;
	float raio = length(MODEL_MATRIX[0].xyz);
	vec3 meio = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	// puxado para a câmera: a luz passa na frente do próprio cristal, mas some atrás de muro e casa
	meio *= 1.0 - 1.6 / length(meio);
	VERTEX = meio + vec3(VERTEX.xy * raio, 0.0);
}

void fragment() {
	float d = clamp(1.0 - 2.0 * length(UV - 0.5), 0.0, 1.0);
	ALBEDO = tom.rgb;
	ALPHA = tom.a * d * d * (0.6 + 0.4 * d);
}
