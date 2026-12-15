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
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = mundo;
	vec2 onda = sin(p.yx * 0.48 + sin(p * 0.73)) + 0.4 * sin(p.yx * 1.73);
	vec2 uv = (p + 0.23 * onda) / 7.2;
	vec3 rocha = texture(pedra, uv).rgb;
	float luz = dot(rocha, vec3(0.25,0.6,0.15));
	float junta = 1.0 - smoothstep(0.19, 0.41, luz);
	float pincel = texture(dunas, p / 7.0).g - 0.7;
	float caminho = texture(trilha, (p + onda * 0.48) / tamanho + 0.5).r;
	vec3 cor = mix(rocha, vec3(0.49,0.49,0.5),0.22) * vec3(0.82,0.82,0.84);
	vec3 folhas = texture(capim, (p + onda * 0.2) / 6.0).rgb;

	// O centro da ronda é gasto pelo trânsito. Nas margens a relva cobre as juntas.
	vec2 q = abs(p + 0.51 * onda);
	// Arredonda os cantos da ronda e liga as pontes laterais às saídas sul.
	vec2 canto = q - vec2(8.0);
	float anel = abs(length(max(canto,vec2(0.0))) + min(max(canto.x,canto.y),0.0) - 4.0);
	float desvio = abs(p.y - 8.0 - 1.9*sin((q.x-22.0)*0.49) + 0.38*onda.y);
	float flanco = max(desvio,abs(q.x-20.5)-8.3);
	float borda = 1.0 - smoothstep(2.15,3.9,anel + 1.2*pincel);
	caminho = max(caminho * 0.72, borda);
	caminho = max(caminho,1.0-smoothstep(1.1,2.46,flanco));
	float acesso = min(q.x, q.y) + max(12.0 - max(q.x, q.y), 0.0);
	float faixa = min(min(anel, acesso),flanco) + 1.6 * pincel;
	float relva = smoothstep(0.65, 1.92, faixa + 0.63 * junta);
	vec3 solo = texture(terra, p / 5.7).rgb * vec3(1.14,1.23,1.17);
	vec3 trilho = mix(solo, folhas, relva);
	float desgaste = smoothstep(0.13, 0.76, 0.78 - luz + 0.22 * relva + pincel);
	vec3 seixo = rocha * vec3(0.91,0.82,0.66);
	cor = mix(cor, mix(seixo, trilho, 0.24 + 0.76 * desgaste), caminho);

	// Os quatro cantos começam a invadir as lajes pelas juntas.
	vec2 margem = abs(p) - vec2(16.8) + 1.45 * onda;
	float frente = min(margem.x, margem.y) + 4.0 * pincel;
	float peso = smoothstep(-5.0, 4.0, frente);
	float cobertura = smoothstep(-2.4, 2.9, frente + 2.2 * junta);
	if (p.x < 0.0) {
		vec3 areia = texture(dunas, uv * 1.23).rgb;
		bool jardim = p.y < 0.0;
		cor *= mix(vec3(1.0), jardim ? vec3(0.64,0.88,0.45) : vec3(1.18,0.91,0.61), peso);
		cor = mix(cor, jardim ? folhas : areia, cobertura * (0.96 + 0.04 * junta));
	} else if (p.y < 0.0) {
		vec3 gelo = mix(vec3(0.15,0.23,0.42),vec3(0.61,0.86,0.99),luz + pincel);
		cor = mix(cor, gelo * (1.0 - 0.33 * junta), peso);
		EMISSION = vec3(0.18,0.25,0.31) * cintila * cobertura * pow(max(0.0, sin(2.0 * TIME + 12.0 * luz + p.y)), 18.0) * junta;
		cor += vec3(0.16,0.25,0.27) * cobertura * smoothstep(0.61,0.84,luz);
	} else {
		vec3 basalto = rocha * vec3(0.39,0.28,0.42);
		cor = mix(cor, basalto, peso);
		float calor = cobertura * smoothstep(-1.35,0.35, sin(p.x * 0.83 + onda.y) + cos(p.y * 0.67));
		float veio = 1.0 - smoothstep(0.25,0.43,luz);
		cor += vec3(0.63,0.145,0.035) * calor * junta;
		EMISSION = (1.0 + pulso * 0.32 * sin(TIME * 1.7 + p.x)) * calor * (vec3(1.65,0.52,0.09) * veio + vec3(0.33,0.065,0.02) * junta);
	}
	// Ramais entre o lago e a sebe ao norte, entre as casas ao sul.
	float longitudinal = abs(q.x - 24.3 + 1.12 * sin(p.y * 0.53));
	float transversal = abs(q.y - (p.y < 0.0 ? 26.95 : 23.7));
	float curva = abs(length(q - vec2(25.0,24.0)) - 8.1);
	float ramal = min(min(longitudinal, transversal), curva + 0.28) + 0.76 * pincel;
	float passagem = (1.0 - smoothstep(0.62,2.16,ramal)) * peso;
	if (p.x < 0.0) {
		vec3 batido = mix(solo, seixo, 0.41);
		cor = mix(cor, batido, passagem * (p.y < 0.0 ? 0.77 : 0.46));
	} else {
		cor = mix(cor, vec3(0.53,0.67,0.78) * (0.48 + luz), passagem * 0.27);
	}
	// Escurece a periferia e mantém as rotas mais claras.
	float periferia = smoothstep(23.0,41.0,length(p));
	// A luz filtrada oscila devagar, só dentro das sombras das copas.
	float copa = texture(sombra_copas, p/tamanho + 0.5).r;
	float fresta = texture(campo,p*0.22 + 0.013*sin(TIME*0.82 + p.yx)).g;
	float sol = smoothstep(0.55,0.71,fresta);
	cor *= mix(vec3(1.0),mix(vec3(0.56,0.65,0.77),vec3(1.18,1.13,0.98),sol),copa);
	ALBEDO = cor * (0.95 - 0.22 * periferia);
	ROUGHNESS = 0.95;
}
