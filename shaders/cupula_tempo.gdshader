// Vidro da Bolha de Duração do Aion (assets/aion/efeitos/cupula_tempo.gd): borda acesa, meridianos de
// relógio e areia escorrendo devagar. O meio fica quase transparente para a luta continuar legível.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 vidro : source_color = vec4(0.22, 0.66, 1.0, 1.0);
uniform vec4 ouro : source_color = vec4(1.0, 0.76, 0.22, 1.0);
uniform float tempo = 0.0;
uniform float abre = 1.0;   // 0 a 1: a cúpula sobe da borda para o topo
uniform float fim = 0.0;    // 1 = sumiu
varying float alto;

void vertex() {
	alto = clamp(VERTEX.y, 0.0, 1.0);
}

void fragment() {
	float borda = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float corte = alto - abre * 1.1;
	if (corte > 0.0) { discard; }
	float frente = smoothstep(-0.12, 0.0, corte) * step(abre, 0.999);
	// 12 meridianos e um anel de horas
	float m = abs(fract(UV.x * 12.0 + tempo * 0.12) - 0.5);
	float linha = smoothstep(0.045, 0.015, m) * smoothstep(0.96, 0.6, alto);
	float anel = smoothstep(0.018, 0.006, abs(alto - 0.52));
	// areia: riscos finos descendo pelo vidro
	float n = texture(ruido, vec2(UV.x * 5.0, alto * 0.7 + tempo * 0.13)).r;
	float areia = smoothstep(0.6, 0.78, n) * 0.35;
	float base = smoothstep(0.22, 0.0, alto);
	float dourado = clamp(max(linha, anel) * 0.75 + frente, 0.0, 1.0);
	float a = clamp(0.1 + borda * 0.72 + areia * 0.6 + base * 0.45, 0.0, 0.85);
	vec3 rgb = mix(vidro.rgb * (0.8 + 0.7 * borda + areia), ouro.rgb * 1.15, dourado);
	a = max(a, dourado * 0.8) * (1.0 - fim);
	if (!FRONT_FACING) { a *= 0.45; }
	ALBEDO = rgb * a;
	ALPHA = a * 0.8;
}
