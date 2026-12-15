// Borda da zona no chão com bloom e glow (15/12/2026, referência do Christopher):
// núcleo branco quente bem emissivo (passa do limiar do bloom do Environment),
// halo largo e macio dos dois lados, pulso discreto e faíscas cintilando na linha.
// A faixa que sobe parede e ponte mora em zona_superficie.gdshader, no relevo.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.82, 0.38, 1.0);
uniform float raio_m = 36.0;
uniform float escala_m = 36.3;
uniform float nucleo_m = 0.12;
uniform float faixa_m = 0.30;
uniform float intensidade = 1.0;
uniform float glow = 0.6;
uniform float halo_m = 1.6;
uniform float tracejado = 0.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float distancia = length(q) * escala_m - raio_m;
	float faixa = 1.0 - smoothstep(faixa_m * 0.5 - 0.025, faixa_m * 0.5, abs(distancia));
	float nucleo = 1.0 - smoothstep(nucleo_m * 0.5 - 0.012, nucleo_m * 0.5, abs(distancia));
	float angulo = atan(q.y, q.x);
	if (tracejado > 0.5) {
		float giro = TIME * 0.12;
		faixa *= step(0.42, fract((angulo / 6.2831853 + giro) * 36.0));
		nucleo *= faixa;
	}
	// Halo largo: cai suave até halo_m, mais forte do lado de fora (vermelho da referência).
	float lado = distancia > 0.0 ? 1.0 : 0.55;
	float halo = exp(-abs(distancia) / max(halo_m, 0.05)) * glow * lado;
	float pulso = 0.9 + 0.1 * sin(TIME * 6.2831853 * 0.9);
	// Faíscas: pontinhos que acendem e apagam ao longo da linha, sem partícula.
	float celula = floor((angulo / 6.2831853 + 0.5) * max(raio_m, 1.0) * 6.0);
	float cintila = step(0.93, hash(celula + floor(TIME * 3.0) * 17.0));
	float faisca = cintila * exp(-abs(distancia) / 0.18) * glow;
	if (faixa <= 0.003 && halo <= 0.008 && faisca <= 0.01) {
		discard;
	}
	vec3 branco_quente = vec3(1.0, 0.97, 0.90);
	vec3 dourado = vec3(1.0, 0.72, 0.30);
	vec3 rosa_fora = vec3(1.0, 0.35, 0.55);
	vec3 cor_halo = mix(dourado, rosa_fora, smoothstep(0.0, halo_m, distancia));
	vec3 rgb = mix(cor_halo, branco_quente, clamp(nucleo + faixa * 0.45, 0.0, 1.0));
	ALBEDO = rgb;
	ALPHA = clamp(cor.a * max(faixa, nucleo) + halo * 0.38 + faisca * 0.8, 0.0, 1.0) * pulso;
	// Emissão acima de 1 no núcleo e nas faíscas: é o que o bloom do Environment espalha.
	EMISSION = rgb * intensidade * pulso * (0.8 + nucleo * 2.6 + faixa * 0.9 + halo * 0.9 + faisca * 2.2);
}
