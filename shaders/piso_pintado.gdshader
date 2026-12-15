shader_type spatial;
render_mode specular_disabled;

uniform sampler2D pedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D capim : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dunas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trilha : filter_linear, repeat_disable;
uniform sampler2D sombra_copas : filter_linear, repeat_disable;
uniform sampler2D campo : filter_linear_mipmap, repeat_enable;
uniform vec2 tamanho;
uniform float pulso = 0.6;
uniform float cintila = 0.6;

uniform vec3 cor_calcario_sombra;
uniform vec3 cor_calcario_luz;
uniform vec3 cor_terra_batida;
uniform vec3 cor_seixo;
uniform vec3 cor_jardim;
uniform vec3 cor_areia;
uniform vec3 cor_gelo_sombra;
uniform vec3 cor_gelo_luz;
uniform vec3 cor_cintilacao;
uniform vec3 cor_reflexo_gelo;
uniform vec3 cor_basalto;
uniform vec3 cor_brasa;
uniform vec3 cor_lava_nucleo;
uniform vec3 cor_lava_borda;
uniform vec3 cor_ramal_frio;
uniform vec3 cor_copa_sombra;
uniform vec3 cor_copa_luz;

uniform vec2 origem_biomas;
uniform vec2 inicio_biomas;
uniform vec2 transicao_cor;
uniform vec2 transicao_cobertura;
uniform float ondulacao_frente;
uniform float relevo_frente;
uniform float avanco_juntas;
uniform vec2 limites_calor;
uniform vec2 limites_veio;
uniform vec2 limites_geada;
uniform vec2 limites_periferia;

uniform float canto_ronda;
uniform float raio_ronda;
uniform float altura_desvio;
uniform float inicio_desvio;
uniform float centro_flanco;
uniform float largura_flanco;
uniform float fim_acesso;
uniform float eixo_ramal;
uniform float ramal_norte;
uniform float ramal_sul;
uniform float raio_curva;
uniform vec2 centro_curva;
uniform vec2 largura_ronda;
uniform vec2 largura_desvio;
uniform vec2 largura_ramal;

varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = mundo - origem_biomas;
	vec2 onda = sin(p.yx * 0.48 + sin(p * 0.73)) + 0.4 * sin(p.yx * 1.73);
	vec2 uv = (p + 0.23 * onda) / 7.2;
	vec3 rocha = texture(pedra, uv).rgb;
	float luz = dot(rocha, vec3(0.25,0.6,0.15));
	float junta = 1.0 - smoothstep(0.19, 0.41, luz);
	float pincel = texture(dunas, p / 7.0).g - 0.7;
	float caminho = texture(trilha, (p + onda * 0.48) / tamanho + 0.5).r;
	// Variações largas quebram a repetição sem duplicar as juntas dos biomas.
	float mancha = texture(campo, p / 16.0).g;
	float outra_laje = texture(pedra, uv.yx * 1.31 + 0.34).g;
	float valor = mix(luz, outra_laje, smoothstep(0.43,0.58,mancha));
	vec3 cor = mix(cor_calcario_sombra,cor_calcario_luz,valor);
	cor *= 0.88 + 0.19 * mancha + 0.10 * pincel;
	vec3 folhas = texture(capim, (p + onda * 0.2) / 6.0).rgb;

	// O centro da ronda é gasto pelo trânsito. Nas margens a relva cobre as juntas.
	vec2 q = abs(p + 0.51 * onda);
	// Arredonda os cantos da ronda e liga as pontes laterais às saídas sul.
	vec2 canto = q - vec2(canto_ronda);
	float anel = abs(length(max(canto,vec2(0.0))) + min(max(canto.x,canto.y),0.0) - raio_ronda);
	float desvio = abs(p.y - altura_desvio - 1.9*sin((q.x-inicio_desvio)*0.49) + 0.38*onda.y);
	float flanco = max(desvio,abs(q.x-centro_flanco)-largura_flanco);
	float borda = 1.0 - smoothstep(largura_ronda.x, largura_ronda.y,anel + 1.2*pincel);
	caminho = max(caminho * 0.72, borda);
	caminho = max(caminho,1.0-smoothstep(largura_desvio.x, largura_desvio.y,flanco));
	float acesso = min(q.x, q.y) + max(fim_acesso - max(q.x, q.y), 0.0);
	float faixa = min(min(anel, acesso),flanco) + 1.6 * pincel;
	float relva = smoothstep(0.65, 1.92, faixa + 0.63 * junta);
	vec3 solo = texture(terra, p / 5.7).rgb * cor_terra_batida;
	vec3 trilho = mix(solo, folhas, relva);
	float desgaste = smoothstep(0.13, 0.76, 0.78 - luz + 0.22 * relva + pincel);
	vec3 seixo = rocha * cor_seixo;
	cor = mix(cor, mix(seixo, trilho, 0.24 + 0.76 * desgaste), caminho);

	// Os quatro cantos começam a invadir as lajes pelas juntas.
	vec2 margem = abs(p) - inicio_biomas + ondulacao_frente * onda;
	float frente = min(margem.x, margem.y) + relevo_frente * pincel;
	float peso = smoothstep(transicao_cor.x, transicao_cor.y, frente);
	float cobertura = smoothstep(transicao_cobertura.x, transicao_cobertura.y, frente + avanco_juntas * junta);
	if (p.x < 0.0) {
		vec3 areia = texture(dunas, uv * 1.23).rgb;
		bool jardim = p.y < 0.0;
		cor *= mix(vec3(1.0), jardim ? cor_jardim : cor_areia, peso);
		cor = mix(cor, jardim ? folhas : areia, cobertura * (0.96 + 0.04 * junta));
	} else if (p.y < 0.0) {
		vec3 gelo = mix(cor_gelo_sombra,cor_gelo_luz,luz + pincel);
		cor = mix(cor, gelo * (1.0 - 0.33 * junta), peso);
		EMISSION = cor_cintilacao * cintila * cobertura * pow(max(0.0, sin(2.0 * TIME + 12.0 * luz + p.y)), 18.0) * junta;
		cor += cor_reflexo_gelo * cobertura * smoothstep(limites_geada.x, limites_geada.y,luz);
	} else {
		vec3 basalto = rocha * cor_basalto;
		cor = mix(cor, basalto, peso);
		float calor = cobertura * smoothstep(limites_calor.x, limites_calor.y, sin(p.x * 0.83 + onda.y) + cos(p.y * 0.67));
		float veio = 1.0 - smoothstep(limites_veio.x, limites_veio.y,luz);
		cor += cor_brasa * calor * junta;
		EMISSION = (1.0 + pulso * 0.32 * sin(TIME * 1.7 + p.x)) * calor * (cor_lava_nucleo * veio + cor_lava_borda * junta);
	}
	// Ramais entre o lago e a sebe ao norte, entre as casas ao sul.
	float longitudinal = abs(q.x - eixo_ramal + 1.12 * sin(p.y * 0.53));
	float transversal = abs(q.y - (p.y < 0.0 ? ramal_norte : ramal_sul));
	float curva = abs(length(q - centro_curva) - raio_curva);
	float ramal = min(min(longitudinal, transversal), curva + 0.28) + 0.76 * pincel;
	float passagem = (1.0 - smoothstep(largura_ramal.x, largura_ramal.y,ramal)) * peso;
	if (p.x < 0.0) {
		vec3 batido = mix(solo, seixo, 0.41);
		cor = mix(cor, batido, passagem * (p.y < 0.0 ? 0.77 : 0.46));
	} else {
		cor = mix(cor, cor_ramal_frio * (0.48 + luz), passagem * 0.27);
	}
	// Escurece a periferia e mantém as rotas mais claras.
	float periferia = smoothstep(limites_periferia.x, limites_periferia.y,length(p));
	// A luz filtrada oscila devagar, só dentro das sombras das copas.
	float copa = texture(sombra_copas, p/tamanho + 0.5).r;
	float fresta = texture(campo,p*0.22 + 0.013*sin(TIME*0.82 + p.yx)).g;
	float sol = smoothstep(0.55,0.71,fresta);
	cor *= mix(vec3(1.0),mix(cor_copa_sombra,cor_copa_luz,sol),copa);
	ALBEDO = cor * (0.95 - 0.22 * periferia);
	ROUGHNESS = 0.95;
}
