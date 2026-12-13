// Cor fora da Zona Juízo Celestial nas superfícies do mapa: paredes, telhados,
// água, vegetação e props. Roda como next_pass só dos materiais do mapa, então
// herói, skill, VFX, placa e HUD nunca são pintados. Não é pós-processo.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, fog_disabled;

global uniform vec2 zona_centro_m;
global uniform float zona_raio_m;
global uniform float zona_cor_forca;
global uniform vec3 zona_cor;

uniform float alfa_fade = 1.0;

varying vec3 mundo;

void vertex() {
	// Desloca um fio para fora da superfície para não brigar no teste de profundidade.
	VERTEX += NORMAL * 0.02;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = length(mundo.xz - zona_centro_m);
	float fora = smoothstep(zona_raio_m - 0.04, zona_raio_m + 0.12, d);
	if (fora <= 0.003 || alfa_fade <= 0.003) {
		discard;
	}
	// Overlay rosa violeta translúcido, na leitura da referência BAPBAP: a cor
	// própria do mapa continua reconhecível sob o véu quente e leve.
	// A fronteira e o glow fazem a leitura principal, não uma tinta pesada.
	vec3 tinta = zona_cor;
	ALBEDO = tinta;
	ALPHA = fora * clamp(zona_cor_forca, 0.0, 0.30) * alfa_fade;
}
