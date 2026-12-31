shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float idade = 0.0;
uniform bool maca = false;
varying vec2 radial;

void vertex() {
	// Direção projetada acompanha a inclinação da câmera e o giro da maça.
	radial = (MODELVIEW_MATRIX * vec4(VERTEX, 0.0)).xy;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float k = clamp(idade / (maca ? 0.45 : 1.0), 0.0, 1.0);
	float abre = k * (2.0 - k);
	float raio = maca ? mix(0.38, 1.0, abre) : mix(0.12, 0.94, abre);
	float x = (d - raio) / 0.31;
	if (abs(x) >= 1.0 || d >= 1.0 || d < 0.001) { discard; }

	float faixa = (1.0 - smoothstep(0.0, 1.0, abs(x))) * (1.0 - smoothstep(0.93, 1.0, d));
	if (maca) {
		faixa *= smoothstep(cos(1.31), 0.58, p.x / d);
	}
	if (faixa < 0.001) { discard; }

	float pulso = smoothstep(0.0, 0.09, idade) * (1.0 - smoothstep(0.36, maca ? 0.66 : 1.0, idade));
	vec2 passo = normalize(radial) / VIEWPORT_SIZE * clamp(VIEWPORT_SIZE.y / 720.0, 0.75, 2.0);
	vec2 centro = SCREEN_UV + passo * ((9.0 + 8.0 * x) * faixa * pulso);
	vec2 desvio = passo * (7.5 * faixa * pulso);
	ALBEDO = vec3(textureLod(tela, centro + desvio, 0.0).r,
	              textureLod(tela, centro, 0.0).g,
	              textureLod(tela, centro - desvio, 0.0).b);
	// A borda luminosa continua legível mesmo sobre uma superfície lisa.
	vec3 quente = vec3(1.0, 0.24, 0.025);
	vec3 fria = vec3(0.02, 0.58, 1.0);
	float borda = 1.0 - smoothstep(0.0, 0.24, abs(abs(x) - 0.22));
	ALBEDO += mix(fria, quente, smoothstep(-0.12, 0.12, x)) * borda * 0.68;
	ALPHA = faixa * pulso;
}
