shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Recorte de parede alta (leitura BAPBAP): a construção NÃO vira vidro inteiro.
// Só abre uma janela elíptica suave onde ela tapa o herói, acima da parede
// baixa. O resto do telhado e da parede continua sólido, e a borda do recorte
// ganha um fio escuro para a silhueta continuar legível.
// Números em data/mapas3d/kit_modular.json, bloco fade_parede.

uniform vec4 cor_base : source_color = vec4(1.0);
uniform sampler2D tex_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float usa_textura = 0.0;
uniform float usa_triplanar = 0.0;
uniform float escala_textura = 0.18;
uniform float usa_cor_vertice = 0.0;
uniform float rugosidade = 0.9;
uniform float metalico = 0.0;
uniform vec3 emissao : source_color = vec3(0.0);

// janela do recorte, em metros do mundo
uniform vec2 centro_heroi = vec2(0.0);   // xz do herói seguido pela câmera
uniform float forca_recorte = 0.0;       // 0 sólido, 1 recorte aberto
uniform float raio_x = 2.3;
uniform float raio_z = 3.4;
uniform float desloca_sul = 1.6;         // centro da elipse puxado para a câmera
uniform float altura_corte = 1.15;       // abaixo disso é parede baixa, fica sólida
uniform float opacidade_dentro = 0.08;   // fantasma leve dentro do recorte
uniform float suavidade = 0.38;          // largura da borda suave, em fração do raio
uniform float altura_teto = 2.2;         // acima disso o teto some quase inteiro

varying vec3 mundo;
varying vec3 normal_mundo;
varying vec4 cor_vert;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	cor_vert = COLOR;
}

vec3 amostra_triplanar() {
	vec3 pesos = pow(abs(normal_mundo), vec3(4.0));
	pesos /= max(0.001, pesos.x + pesos.y + pesos.z);
	vec3 cx = texture(tex_albedo, mundo.zy * escala_textura).rgb;
	vec3 cy = texture(tex_albedo, mundo.xz * escala_textura).rgb;
	vec3 cz = texture(tex_albedo, mundo.xy * escala_textura).rgb;
	return cx * pesos.x + cy * pesos.y + cz * pesos.z;
}

void fragment() {
	vec3 cor = cor_base.rgb;
	if (usa_textura > 0.5) {
		cor *= usa_triplanar > 0.5 ? amostra_triplanar()
			: texture(tex_albedo, UV * escala_textura).rgb;
	}
	if (usa_cor_vertice > 0.5) {
		cor *= cor_vert.rgb;
	}
	// distância elíptica ao herói: 0 no centro, 1 na borda da janela
	vec2 d = (mundo.xz - centro_heroi - vec2(0.0, desloca_sul)) / vec2(raio_x, raio_z);
	float dist = length(d);
	float janela = 1.0 - smoothstep(1.0 - suavidade, 1.0, dist);
	// parede baixa nunca recorta: transição curta acima da altura do corte
	float acima = smoothstep(altura_corte, altura_corte + 0.35, mundo.y);
	// teto some quase inteiro (senão sobra a laje branca do interior),
	// parede alta só abre na janela, parede baixa fica sólida
	float teto = smoothstep(altura_teto, altura_teto + 0.8, mundo.y);
	float corte = max(janela * acima, teto * 0.94) * forca_recorte;
	float alfa = mix(1.0, opacidade_dentro, corte);
	// fio escuro na borda do recorte, como contorno da silhueta cortada
	float fio = smoothstep(0.72, 0.92, dist) * (1.0 - smoothstep(0.92, 1.05, dist));
	fio *= acima * forca_recorte;
	cor = mix(cor, cor * 0.55, fio * 0.55);
	cor *= mix(1.0, 0.5, corte);  // fantasma escuro, sem laje branca estourada
	alfa = max(alfa, fio * 0.55);
	ALBEDO = cor;
	ALPHA = alfa;
	ROUGHNESS = rugosidade;
	METALLIC = metalico;
	EMISSION = emissao * (1.0 - corte);
}
