shader_type spatial;
// Terceiro golpe da maça: a lua de luz que sai do ponto da batida e corre até a beira da área.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 nucleo : source_color = vec4(1.0);
uniform float meio_arco = 1.31;     // metade da abertura, em radianos
uniform float raio = 0.4;           // onde está a beira da frente, 1 = fim da área
uniform float grossura = 0.3;
uniform float forca = 1.0;

vec4 luz_em(vec2 uv) {
	vec2 p = (uv - 0.5) * 2.0;
	float ang = abs(atan(p.y, p.x)) / meio_arco;
	if (ang > 1.0) { return vec4(0.0); }
	float gordo = grossura * sqrt(1.0 - ang * ang);          // cheia no meio, fina nas duas pontas
	float t = (raio - length(p)) / max(gordo, 0.001);        // 0 na beira da frente, 1 atrás
	float a = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.35, 1.0, t));
	float fio = smoothstep(0.03, 0.10, t) * (1.0 - smoothstep(0.14, 0.45, t));
	a = clamp(a * cor.a * forca, 0.0, 1.0);
	return vec4(mix(cor.rgb, nucleo.rgb, fio) * a, a * 0.92);
}

void fragment() {
	vec2 delta = (UV - 0.5) * 0.008 * forca;
	vec4 quente = luz_em(UV - delta);
	vec4 base = luz_em(UV);
	vec4 fria = luz_em(UV + delta);
	// Cor pré-multiplicada. O fio claro se divide sem tingir o miolo da maça.
	float r = 0.28 * max(quente.r - base.r, 0.0);
	float b = 0.28 * max(fria.b - base.b, 0.0);
	ALBEDO = base.rgb + vec3(1.0, 0.2, 0.01) * r + vec3(0.0, 0.48, 1.0) * b;
	float cobertura = max(base.a, max(r, b) * 0.85);
	// Fora da lua, nem a névoa da arena deve revelar o plano da maça.
	if (cobertura < 0.004) { discard; }
	ALPHA = cobertura;
}
