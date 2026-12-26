shader_type spatial;
// Chão da runa enquanto alguém canaliza: trilho que enche em volta, riscos de luz que correm para a pedra
// e a onda que abre quando a captura termina. Um plano só, sem textura. Quem manda: arena3d/runas_3d.gd.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(0.4, 0.7, 1.0);
uniform float k : hint_range(0.0, 1.0) = 0.0;       // quanto da captura já foi
uniform float ativo : hint_range(0.0, 1.0) = 0.0;   // entra e sai suave
uniform float onda : hint_range(0.0, 1.0) = 0.0;    // 1 = acabou de capturar, desce até 0

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float volta = fract(atan(p.x, -p.y) / TAU + 1.0);   // 0 no norte, sentido horário
	float risca = fwidth(r) * 1.5;
	// trilho e a parte cheia, com a ponta acesa
	float trilho = smoothstep(0.895 - risca, 0.895, r) * (1.0 - smoothstep(0.95, 0.95 + risca, r));
	float cheio = trilho * step(volta, k);
	float ponta = trilho * smoothstep(0.07, 0.0, k - volta) * step(volta, k);
	// riscos que correm da beira para a pedra, cada um no seu tempo
	float raia = volta * 34.0;
	float n = fract(sin(floor(raia) * 78.233) * 43758.545);
	float fino = smoothstep(0.022, 0.006, abs(fract(raia) - 0.5) / 34.0 * TAU * r);
	float corre = fract(r * 0.9 + TIME * (0.55 + 0.5 * n) + n);
	float risco = fino * smoothstep(0.45, 1.0, corre) * smoothstep(0.24, 0.42, r) * (1.0 - smoothstep(0.72, 0.84, r)) * step(0.35, n);
	float claro = (1.0 - smoothstep(0.2, 0.85, r)) * (0.14 + 0.30 * k);
	float a = ativo * max(max(trilho * 0.28, cheio * 0.95), max(risco * 0.95, claro));
	vec3 c = mix(cor, vec3(1.0), clamp(ponta * 0.85 + risco * 0.35, 0.0, 1.0));
	// onda da captura completa
	float frente = 1.0 - onda;
	float anel = smoothstep(0.16, 0.0, abs(r - frente)) * step(0.001, onda) * onda;
	c = mix(c, vec3(1.0), anel * 0.4);
	ALBEDO = c;
	ALPHA = clamp(max(a, anel), 0.0, 1.0) * (1.0 - smoothstep(0.97, 1.0, r));
}
