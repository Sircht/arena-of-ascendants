shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never;

// Casca presa à malha, com espessura em metros. No recorte da parede alta ela
// abre junto da janela (mesmos números de shaders/recorte_parede.gdshader),
// senão sobraria a caixa desenhada em volta do herói.
uniform float alfa_contorno : hint_range(0.0, 1.0) = 1.0;
uniform vec2 centro_heroi = vec2(0.0);
uniform float forca_recorte = 0.0;
uniform float raio_x = 2.2;
uniform float raio_z = 4.6;
uniform float desloca_sul = 1.8;
uniform float altura_corte = 1.15;
uniform float suavidade = 0.7;
uniform float altura_teto = 2.2;

varying vec3 mundo;

void vertex() {
	VERTEX += NORMAL * 0.036;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float dist_m = length(mundo.xz - centro_heroi - vec2(0.0, desloca_sul));
	float janela = 1.0 - smoothstep(raio_x, raio_z, dist_m);
	float acima = smoothstep(altura_corte, altura_corte + suavidade, mundo.y);
	float teto = smoothstep(altura_teto, altura_teto + 0.8, mundo.y) * max(janela, 0.9);
	float corte = max(janela * acima, teto) * forca_recorte;
	ALBEDO = vec3(0.16, 0.15, 0.19);
	ALPHA = alfa_contorno * (1.0 - corte * 0.82);
}
