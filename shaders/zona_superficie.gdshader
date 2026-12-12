// Cor fora da Zona Juízo Celestial nas superfícies do mapa: paredes, telhados,
// água, vegetação e props. Roda como next_pass só dos materiais do mapa, então
// herói, skill, VFX, placa e HUD nunca são pintados. Não é pós-processo.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, fog_disabled;

global uniform vec2 zona_centro_m;
global uniform float zona_raio_m;
global uniform float zona_cor_forca;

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
	// Violeta celestial escuro e dessaturado: a superfície perde cor e luz
	// ao sair da área segura, com transição nítida na fronteira da regra.
	vec3 tinta = vec3(0.10, 0.05, 0.24);
	ALBEDO = tinta;
	ALPHA = fora * clamp(zona_cor_forca, 0.0, 0.75) * alfa_fade;
	EMISSION = tinta * 0.10;
}
