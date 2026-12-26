shader_type spatial;
// Feixe de quem canaliza até a runa: núcleo claro, halo na cor do time e dois fios que se trançam, com a luz
// correndo para a pedra. É uma fita só, sempre virada para a câmera. Pontas em metros do mundo.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;

uniform vec3 de;     // mão do herói
uniform vec3 ate;    // pedra
uniform vec3 cor : source_color = vec3(0.4, 0.7, 1.0);
uniform float largura = 0.62;
uniform float k : hint_range(0.0, 1.0) = 0.0;       // engrossa conforme a captura avança
uniform float ativo : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	vec3 p = mix(de, ate, UV.x);
	vec3 lado = normalize(cross(ate - de, CAMERA_POSITION_WORLD - p));
	VERTEX = p + lado * (UV.y - 0.5) * 2.0 * largura;
}

void fragment() {
	float y = (UV.y - 0.5) * 2.0;
	float x = UV.x;
	float solto = sin(x * PI);                       // preso nas pontas, solto no meio
	float t = TIME * 7.0;
	float grosso = 0.10 + 0.05 * k + 0.015 * sin(TIME * 19.0);
	float nucleo = smoothstep(grosso, grosso * 0.5, abs(y));
	float halo = pow(max(0.0, 1.0 - abs(y) / (0.7 + 0.25 * k)), 1.8) * 0.7;
	float o1 = sin(x * 11.0 - t) * 0.5 * solto;
	float o2 = sin(x * 11.0 - t + PI) * 0.5 * solto;
	float fios = max(smoothstep(0.085, 0.02, abs(y - o1)), smoothstep(0.085, 0.02, abs(y - o2)));
	float pulso = smoothstep(0.75, 1.0, sin(x * 9.0 - TIME * 11.0) * 0.5 + 0.5);
	float beira = smoothstep(grosso * 2.6, grosso * 1.5, abs(y));   // contorno na cor do time
	// clarão nas duas pontas
	float pontas = pow(max(0.0, 1.0 - length(vec2((1.0 - x) * 5.0, y))), 1.5) + pow(max(0.0, 1.0 - length(vec2(x * 6.0, y * 1.2))), 1.5) * 0.8;
	float branco = clamp(nucleo * (0.65 + 0.35 * pulso) + pontas * 0.8, 0.0, 1.0);
	ALBEDO = mix(cor, vec3(1.0), max(branco, fios * 0.55));
	ALPHA = ativo * clamp(max(max(max(nucleo, beira), fios * 0.95), halo * (0.8 + 0.5 * pulso) + pontas), 0.0, 1.0);
}
