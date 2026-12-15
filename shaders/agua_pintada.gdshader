shader_type spatial;
render_mode unshaded;

uniform sampler2D leito : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float intensidade = 0.7;
varying vec2 mundo;
varying vec4 margens;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	// Distâncias ao redor da célula, corrigidas até cada vértice.
	margens = INSTANCE_CUSTOM + vec4(VERTEX.xz, -VERTEX.xz);
}

float faixa(float x, float largura) {
	return 1.0 - smoothstep(largura, largura + 0.035, abs(x));
}

// As duas frentes de luz mais próximas se encontram nas cáusticas.
// A terceira arredonda as junções entre três células de água.
vec3 distancias(vec2 uv, float t) {
	vec2 grade = floor(uv);
	vec2 local = fract(uv);
	vec3 d = vec3(8.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 vizinho = vec2(float(x),float(y));
			vec2 id = grade + vizinho;
			vec2 fase = vec2(dot(id, vec2(127.1,311.7)),dot(id,vec2(269.5,183.3)));
			vec2 centro = 0.5 + 0.32 * sin(fase + t * vec2(0.71,0.92));
			float r = length(vizinho + centro - local);
			d = vec3(min(d.x,r), min(d.y,max(d.x,r)), min(d.z,max(d.y,r)));
		}
	}
	return d;
}

void fragment() {
	float t = TIME * 0.74;
	vec2 corrente = mundo + vec2(0.046,-0.09)*t;
	vec2 p = corrente * vec2(0.74,1.02);
	vec2 onda = sin(2.83*p.yx + sin(2.4*p + t*0.59) + t*vec2(0.46,-0.51));
	vec2 uv = p + 0.135*onda + 0.042*sin(p.yx*6.3 + onda + t*0.86);
	vec3 d = distancias(uv, t);
	float distancia = min(min(margens.x,margens.y),min(margens.z,margens.w));
	float pulso = 0.5 + 0.5*sin(3.2*uv.x - 2.7*uv.y + t*1.6);
	float junta = 1.0 - smoothstep(0.0,0.21,d.z-d.x);
	float linha = max(0.0, d.y - d.x - 0.037 * junta * junta);
	float halo = 1.0 - smoothstep(0.0,0.31,linha);
	float fio = 1.0 - smoothstep(0.009,0.041 + 0.046*junta,linha);
	float abertura = smoothstep(0.68,1.0,pulso);
	float duplo = faixa(linha - 0.13 * abertura,0.007);
	float rede = mix(fio,duplo,abertura) * (0.30 + 0.53*pulso + 0.44*junta);
	// A refração desloca a imagem do leito, mantendo as pedras no lugar.
	vec3 agua = texture(ruido, corrente * vec2(0.08,0.14)).rgb;
	vec2 refracao = 0.028 * onda + (agua.rg - 0.5) * 0.14;
	vec3 pedra = texture(leito, (mundo + refracao) / 4.4).rgb;
	float raso = 1.0 - smoothstep(0.40,1.62,distancia + 0.8*(agua.r-0.5));
	vec3 profundo = mix(vec3(0.065,0.245,0.32),vec3(0.11,0.435,0.46),agua.g);
	vec3 margem = vec3(0.16,0.39,0.38) + pedra * vec3(0.28,0.33,0.24);
	vec3 cor = mix(profundo,margem,raso);
	cor += vec3(0.035,0.082,0.089) * (onda.x + 0.38*onda.y);
	// Luz refratada, mais visível sobre os bancos rasos.
	float sol = smoothstep(0.18,0.74,agua.b);
	cor += vec3(0.085,0.15,0.14) * halo * (0.25 + sol * 0.58);
	cor += vec3(0.28,0.39,0.34) * rede * intensidade * (0.18 + sol * 0.68 + raso*0.31);
	// Reflexos prateados curtos na superfície, interrompidos pela correnteza.
	float risco = texture(ruido, corrente*vec2(0.12,0.77) + refracao * 0.6).r;
	float reflexo = smoothstep(0.70,0.84,risco) * smoothstep(0.52,0.74,agua.g);
	cor += vec3(0.54,0.67,0.71) * reflexo * intensidade;
	float espuma = faixa(distancia - 0.41 - 0.053*onda.y,0.016);
	cor *= mix(0.52,1.0,smoothstep(0.30,0.74,distancia));
	ALBEDO = cor + vec3(0.32,0.39,0.37) * espuma * (0.15+0.6*pulso);
}
