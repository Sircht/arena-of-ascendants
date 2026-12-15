shader_type spatial;
render_mode unshaded;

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

void fragment() {
	vec2 p = mundo;
	float t = TIME;
	float d = min(min(margens.x, margens.y), min(margens.z, margens.w));
	float onda = sin(p.x * 3.4 + sin(p.y * 3.0 + t) + t * 1.3);
	float curva = sin(5.1 * p.y + onda + t * 0.85);
	float vinco = sin(9.0 * p.y + 1.3 * onda + 0.8 * curva - t * 1.35);
	float luz = 0.5 + 0.5 * sin(p.x * 2.1 + p.y * 3.3 + curva - t);
	float fundo = smoothstep(0.32, 1.95, d + 0.11 * curva);
	vec3 cor = mix(vec3(0.13,0.69,0.69), vec3(0.07,0.32,0.48), fundo);
	cor += vec3(0.025,0.095,0.11) * (0.45 * onda + 0.36 * curva + 0.19 * vinco);
	// Reflexos em traços interrompidos e espuma onde a água bate na alvenaria.
	float reflexo = faixa(vinco - 0.84, 0.055) * smoothstep(0.53,0.94,luz);
	float espuma = faixa(d - 0.42 - 0.055 * onda - 0.04 * curva, 0.024);
	espuma += 0.48 * faixa(d - 0.59 + 0.06 * vinco, 0.014) * luz;
	cor *= mix(0.48, 1.0, smoothstep(0.25,0.62,d));
	cor += vec3(0.62,0.89,0.92) * (espuma * (0.35 + 0.45*luz) + reflexo * intensidade);
	ALBEDO = cor;
}
