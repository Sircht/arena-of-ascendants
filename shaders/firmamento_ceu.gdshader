shader_type spatial;
// Meteoro da Queda do Firmamento (Atlas): pedra com textura de ceu pintada no
// shader, azul profundo, nebulosa, estrelas, sol dourado e poeira estelar.
// Cores vem de data/atlas_3d.json (cores) via jogo_base.gd.
uniform vec4 ceu_fundo : source_color = vec4(0.03, 0.08, 0.28, 1.0);
uniform vec4 ceu_claro : source_color = vec4(0.12, 0.42, 1.0, 1.0);
uniform vec4 ciano : source_color = vec4(0.21, 0.91, 0.96, 1.0);
uniform vec4 sol : source_color = vec4(1.0, 0.76, 0.29, 1.0);
uniform float tempo = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	// pedra irregular: desloca pela direcao com ruido barato
	float n = sin(NORMAL.x * 7.0) * cos(NORMAL.y * 6.0) + sin(NORMAL.z * 9.0) * 0.6;
	VERTEX += NORMAL * n * 0.045;
}

void fragment() {
	vec2 uv = UV * vec2(6.0, 3.0);
	// nebulosa: manchas suaves de ceu claro e ciano
	float neb = sin(uv.x * 2.1 + sin(uv.y * 3.7)) * 0.5
		+ sin(uv.y * 4.3 + sin(uv.x * 1.7)) * 0.5;
	vec3 cor = mix(ceu_fundo.rgb, ceu_claro.rgb, smoothstep(-0.4, 1.0, neb) * 0.75);
	cor = mix(cor, ciano.rgb, smoothstep(0.55, 1.0, neb) * 0.35);
	// estrelas: pontos duros em grade com brilho variado
	vec2 grade = uv * 14.0;
	vec2 celula = floor(grade);
	float h = hash(celula);
	vec2 centro = vec2(hash(celula + 7.0), hash(celula + 13.0));
	float dist = length(fract(grade) - centro);
	float estrela = smoothstep(0.10, 0.02, dist) * step(0.72, h);
	estrela *= 0.75 + 0.25 * sin(tempo * 3.0 + h * 40.0);
	cor += vec3(1.0, 0.98, 0.92) * estrela * 1.6;
	// poeira estelar: grao fino dourado e ciano
	float grao = hash(floor(uv * 90.0));
	cor += mix(sol.rgb, ciano.rgb, grao) * step(0.93, grao) * 0.55;
	// sol dourado cravado na pedra, com halo
	vec2 sol_uv = vec2(2.35, 1.35);
	float dsol = length((uv - sol_uv) * vec2(1.0, 1.6));
	cor += sol.rgb * smoothstep(0.55, 0.0, dsol) * 0.85;
	cor = mix(cor, vec3(1.0, 0.92, 0.72), smoothstep(0.20, 0.10, dsol));
	ALBEDO = cor;
	EMISSION = cor * 0.55;
	ROUGHNESS = 0.85;
}
