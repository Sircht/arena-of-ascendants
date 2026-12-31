shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Aro curto com pulso. As cruzes usam o emissor compartilhado da poção.
// O pulso expande só até o aro, cerca de 0,60 m, sem círculo largo.
uniform float tempo = 0.0;
uniform float intensidade = 0.0;

float pulso(float r, float fase) {
	float ciclo = fract(tempo / 1.15 + fase);
	float raio = mix(0.30, 0.72, ciclo);
	float d = abs(r - raio);
	float anel = 1.0 - smoothstep(0.012, 0.075, d);
	float vida = smoothstep(0.0, 0.18, ciclo) * (1.0 - smoothstep(0.62, 1.0, ciclo));
	return anel * vida;
}

void vertex() {
	vec2 p = UV * 2.0 - 1.0;
	VERTEX = vec3(p.x * 0.82, 0.09, p.y * 0.82);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fase = a * 2.0 - tempo * 3.0;
	float d = abs(r - 0.735 - 0.021 * sin(3.0 * a - tempo * 3.2) - 0.014 * sin(tempo * 4.0));
	float brilho = pow(0.5 + 0.5 * cos(fase), 4.0);
	float alpha = 0.86 * (1.0 - smoothstep(0.009, 0.052, d)) + 0.23 * exp(-d * 14.0);
	float onda = pulso(r, 0.0) * 0.55 + pulso(r, 0.5) * 0.38;
	alpha = clamp(alpha + onda, 0.0, 1.0);
	float cobertura = alpha * intensidade;
	if (cobertura < 0.005) { discard; }
	float borda = smoothstep(0.021, 0.05, d);
	vec3 menta = mix(vec3(0.20, 1.0, 0.55), vec3(0.80, 1.0, 0.52), brilho);
	vec3 cor = mix(menta, vec3(0.01, 0.40, 0.20), borda);
	cor = mix(cor, vec3(0.75, 1.0, 0.80), clamp(onda, 0.0, 0.65));
	ALBEDO = cor;
	ALPHA = cobertura;
}
