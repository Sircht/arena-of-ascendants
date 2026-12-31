shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Distorção de impacto no lugar do hitstop, mesma quantidade do prisma da Aurelia.
// O formato acompanha a skill: 0 círculo (explosão), 1 arco (corte), 2 linha (projétil),
// 3 cone (leque), 4 ponto (mordida, centelha). Direção do golpe é o +X local.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float idade = 0.0;
uniform int formato = 0;
uniform float refracao_px : hint_range(0.0, 30.0) = 16.0;
uniform float dispersao_px : hint_range(0.0, 3.0) = 0.75;
varying vec2 radial;
varying vec2 rumo;

void vertex() {
	radial = (MODELVIEW_MATRIX * vec4(VERTEX, 0.0)).xy;
	rumo = (MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xy;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (d >= 1.0 || d < 0.001) { discard; }
	float k = clamp(idade, 0.0, 1.0);
	float abre = k * (2.0 - k);
	float raio = mix(0.12, 0.94, abre);
	float faixa = 0.0;
	if (formato == 2) {
		// linha: frente estreita atravessando na direção do projétil
		float frente = mix(-0.9, 0.95, abre);
		float x = (p.x - frente) / 0.20;
		faixa = (1.0 - smoothstep(0.0, 1.0, abs(x))) * (1.0 - smoothstep(0.06, 0.18, abs(p.y)));
	} else if (formato == 4) {
		// ponto: disco curto pulsando no alvo
		float r2 = mix(0.08, 0.38, abre);
		faixa = 1.0 - smoothstep(r2 * 0.55, r2, d);
	} else {
		float x = (d - raio) / 0.20;
		if (abs(x) >= 1.0) { discard; }
		faixa = (1.0 - smoothstep(0.0, 1.0, abs(x))) * (1.0 - smoothstep(0.93, 1.0, d));
		if (formato == 1) {
			faixa *= smoothstep(cos(1.25), 0.45, p.x / d);
		} else if (formato == 3) {
			faixa *= smoothstep(cos(0.62), 0.72, p.x / d);
		}
	}
	if (faixa < 0.001) { discard; }
	float pulso = smoothstep(0.0, 0.09, idade) * (1.0 - smoothstep(0.36, 1.0, idade));
	vec2 dir_tela = (formato == 2 || formato == 3) ? rumo : radial;
	vec2 passo = normalize(dir_tela + vec2(0.0001)) / VIEWPORT_SIZE * clamp(VIEWPORT_SIZE.y / 720.0, 0.75, 2.0);
	float peso = faixa * pulso * smoothstep(0.0, 0.22, d);
	vec2 centro = SCREEN_UV + passo * (refracao_px * peso);
	vec2 desvio = passo * (dispersao_px * peso);
	ALBEDO = vec3(textureLod(tela, centro + desvio, 0.0).r,
	              textureLod(tela, centro, 0.0).g,
	              textureLod(tela, centro - desvio, 0.0).b);
	ALPHA = smoothstep(0.0, 0.4, peso) * 0.85;
}
