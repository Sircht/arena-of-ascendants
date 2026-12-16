shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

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
uniform float raio_x = 2.2;   // raio interno: fade cheio
uniform float raio_z = 4.6;   // raio externo: sólido de novo
uniform float desloca_sul = 1.8;         // centro da elipse puxado para a câmera
uniform float altura_corte = 1.15;       // abaixo disso é parede baixa, fica sólida
uniform float opacidade_dentro = 0.14;   // fantasma leve dentro do recorte
uniform float suavidade = 0.7;           // largura da transição de altura, em metros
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
	// Opacidade por DISTÂNCIA ao herói (método do vídeo de parede que o
// Christopher mandou, 2I0FyEbu7hE): gradiente largo e suave, sem janela
// dura, sem anel escuro e sem teto sumindo inteiro. Perto do herói a
// construção fica translúcida e a textura continua legível; longe, sólida.
// depth_draw_never: com depth escrito, o fantasma virava laje que tapava
// o interior e o herói. Números em kit_modular.json, fade_parede.
	float dist_m = length(mundo.xz - centro_heroi - vec2(0.0, desloca_sul));
	float janela = 1.0 - smoothstep(raio_x, raio_z, dist_m);
	// parede baixa nunca some: transição de altura larga e suave
	float acima = smoothstep(altura_corte, altura_corte + suavidade, mundo.y);
	float corte = janela * acima * forca_recorte;
	float alfa = mix(1.0, opacidade_dentro, corte);
	// teto e laje virados para cima somem mais forte perto do herói: é a
	// superfície que tapa o corpo na câmera de 60 graus. Parede vertical
	// mantém o fantasma legível, teto não vira laje branca.
	float teto = smoothstep(altura_teto, altura_teto + 0.8, mundo.y)
		* smoothstep(0.45, 0.8, normal_mundo.y) * max(janela, 0.9) * forca_recorte;
	alfa = mix(alfa, 0.04, teto);
	corte = max(corte, teto);
	// escurece no fantasma: o teto por dentro é branco e clareando virava
	// laje branca tapando o herói; escuro translúcido lê como sombra da casa
	cor *= mix(1.0, 0.55, corte);
	ALBEDO = cor;
	ALPHA = alfa;
	ROUGHNESS = rugosidade;
	METALLIC = metalico;
	EMISSION = emissao * (1.0 - corte);
}
