// Holograma do Passo Anterior do Aion: o MODELO do personagem (assets/aion/3d/aion.glb)
// transformado em projeção translúcida ciano, com scanlines subindo pelo corpo e
// borda luminosa (fresnel) para ler a silhueta de cima. Sem cone, sem polígono:
// quem desenha é a malha animada do próprio Aion (arena3d/heroi_visual_3d.gd).
// Números editáveis em data/holograma_aion.json, sem tocar neste arquivo.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform vec3 cor : source_color = vec3(0.35, 0.90, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.75, 0.98, 1.0);
uniform float opacidade = 0.52;          // corpo da projeção
uniform float opacidade_borda = 0.85;    // silhueta (fresnel)
uniform float scanlines_por_metro = 26.0;
uniform float scanlines_forca = 0.45;    // 0 sem linhas, 1 linhas bem marcadas
uniform float scanlines_velocidade = 1.6;
uniform float pulso_forca = 0.12;
uniform float pulso_velocidade = 3.2;

varying float altura_mundo;

void vertex() {
	altura_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	// scanlines horizontais subindo pelo corpo, presas ao mundo (não escorregam com a pose)
	float linha = 0.5 + 0.5 * sin((altura_mundo * scanlines_por_metro - TIME * scanlines_velocidade) * 6.28318);
	float scan = mix(1.0, 0.35 + 0.65 * linha, scanlines_forca);
	// borda luminosa: de cima, a silhueta do modelo é o que lê primeiro
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float pulso = 1.0 + pulso_forca * sin(TIME * pulso_velocidade);
	vec3 c = mix(cor, cor_borda, fresnel);
	ALBEDO = c * pulso;
	ALPHA = clamp((opacidade * scan + opacidade_borda * fresnel) * pulso, 0.0, 1.0);
}
