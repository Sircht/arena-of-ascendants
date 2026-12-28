shader_type spatial;
// Chão da Marcha do Rei: uma faixa só, queimada, com rachaduras acesas que esfriam. O traço usa o lugar no mundo,
// então não estica nas curvas nem mostra emenda.
// UV.x vai de -1 a 1 entre as beiras. COLOR.r é a idade (0 nova, 1 apagada), COLOR.g o quanto falta para a ponta.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 cinza : source_color = vec3(0.085, 0.035, 0.035);
uniform vec3 brasa : source_color = vec3(0.86, 0.10, 0.03);
uniform vec3 nucleo : source_color = vec3(1.0, 0.62, 0.20);

varying vec2 lugar;

vec2 sorte2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte2(i).x, sorte2(i + vec2(1.0, 0.0)).x, f.x), mix(sorte2(i + vec2(0.0, 1.0)).x, sorte2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// distância até a rachadura mais perto: borda entre as duas pedras vizinhas
float rachadura(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 v = vec2(float(x), float(y));
			float d = length(v + sorte2(i + v) - f);
			d2 = min(max(d, d1), d2);
			d1 = min(d, d1);
		}
	}
	return d2 - d1;
}

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float idade = COLOR.r;
	float n = ruido(lugar * 2.6) * 0.65 + ruido(lugar * 6.5) * 0.35;
	float dentro = (1.0 - abs(UV.x)) * smoothstep(0.0, 1.0, COLOR.g);   // 0 na beira e nas pontas
	float corpo = dentro - n * 0.52 - smoothstep(0.55, 1.0, idade) * 0.7;
	float forma = smoothstep(0.0, 0.05, corpo);
	float r = rachadura(lugar * 1.9 + n * 0.45);
	float calor = (1.0 - smoothstep(0.1, 0.95, idade)) * (0.82 + 0.18 * sin(TIME * 5.0 + n * 14.0));
	float fenda = 1.0 - smoothstep(0.05, 0.05 + 0.13 * calor, r);
	float beira = (1.0 - smoothstep(0.02, 0.13, corpo)) * calor;        // a beira queima por último
	vec3 c = mix(cinza, brasa, clamp(max(fenda, beira) * (0.35 + calor), 0.0, 1.0));
	c = mix(c, nucleo, (1.0 - smoothstep(0.0, 0.07, r)) * smoothstep(0.35, 0.8, calor));
	ALBEDO = c;
	ALPHA = forma * mix(0.86, 0.6, idade);
}
