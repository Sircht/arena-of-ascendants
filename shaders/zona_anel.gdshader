// Fio preciso da Zona Juízo Celestial no chão.
// Núcleo branco e dourado de 0,12 m exatamente sobre o início do dano,
// dentro de uma faixa total de 0,30 m. tracejado desenha o destino da fase.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.82, 0.38, 1.0);
uniform float raio_m = 36.0;
uniform float escala_m = 36.3;
uniform float nucleo_m = 0.12;
uniform float faixa_m = 0.30;
uniform float intensidade = 1.0;
uniform float glow = 0.6;
uniform float tracejado = 0.0;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float distancia = length(q) * escala_m - raio_m;
	float faixa = 1.0 - smoothstep(faixa_m * 0.5 - 0.025, faixa_m * 0.5, abs(distancia));
	float nucleo = 1.0 - smoothstep(nucleo_m * 0.5 - 0.012, nucleo_m * 0.5, abs(distancia));
	if (tracejado > 0.5) {
		float angulo = atan(q.y, q.x);
		float giro = TIME * 0.12;
		faixa *= step(0.42, fract((angulo / 6.2831853 + giro) * 36.0));
		nucleo *= faixa;
	}
	// Glow contido ao redor do fio, sem bloom e sem segunda fronteira.
	float halo = exp(-abs(distancia) / 0.30) * glow;
	if (faixa <= 0.003 && halo <= 0.01) {
		discard;
	}
	vec3 cor_nucleo = mix(vec3(1.0, 0.96, 0.82), vec3(1.0, 0.78, 0.28), 0.45);
	ALBEDO = mix(cor.rgb, cor_nucleo, nucleo);
	ALPHA = clamp(cor.a * max(faixa * 0.55, nucleo) + halo * 0.22, 0.0, 1.0);
	EMISSION = ALBEDO * intensidade * (0.65 + nucleo * 0.75 + halo * 0.45);
}
