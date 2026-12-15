shader_type spatial;
render_mode specular_disabled;

uniform sampler2D pedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D capim : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dunas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trilha : filter_linear, repeat_disable;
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
	vec3 cor = rocha * vec3(0.84,0.83,0.84);
	vec3 folhas = texture(capim, (p + onda * 0.2) / 6.0).rgb;

	// O centro da ronda é gasto pelo trânsito. Nas margens a relva cobre as juntas.
	vec2 q = abs(p + 0.34 * onda);
	float anel = abs(max(q.x, q.y) - 12.0);
	float acesso = min(q.x, q.y) + max(12.0 - max(q.x, q.y), 0.0);
	float faixa = min(anel, acesso) + 1.6 * pincel;
	float relva = smoothstep(0.65, 1.92, faixa + 0.63 * junta);
	vec3 solo = texture(terra, p / 5.7).rgb * vec3(1.14,1.23,1.17);
	vec3 trilho = mix(solo, folhas, relva);
	float desgaste = smoothstep(0.13, 0.76, 0.78 - luz + 0.22 * relva + pincel);
	vec3 seixo = rocha * vec3(0.91,0.82,0.66);
	cor = mix(cor, mix(seixo, trilho, 0.24 + 0.76 * desgaste), caminho);

	// Os quatro cantos começam a invadir as lajes pelas juntas.
	vec2 margem = abs(p) - vec2(18.0) + 1.45 * onda;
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
		float calor = cobertura * smoothstep(-0.85,0.58, sin(p.x * 0.83 + onda.y) + cos(p.y * 0.67));
		float veio = 1.0 - smoothstep(0.21,0.36,luz);
		cor += vec3(0.63,0.145,0.035) * calor * junta;
		EMISSION = (1.0 + pulso * 0.32 * sin(TIME * 1.7 + p.x)) * calor * (vec3(1.65,0.52,0.09) * veio + vec3(0.33,0.065,0.02) * junta);
	}
	ALBEDO = cor;
	ROUGHNESS = 0.95;
}
