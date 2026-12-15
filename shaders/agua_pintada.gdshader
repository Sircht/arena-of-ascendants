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

// Duas correntes lentas fazem os reflexos se alongarem e se desfazerem.
void fragment() {
	float t = TIME * 0.42;
	vec2 corrente = mundo + vec2(0.11,-0.06) * t;
	vec2 onda = texture(ruido, corrente * vec2(0.12,0.24)).rg - 0.5;
	float distancia = min(min(margens.x,margens.y),min(margens.z,margens.w));
	float costa = distancia + 0.32 * onda.x + 0.07 * sin(mundo.x * 6.0 + mundo.y * 4.0 + t);
	float raso = 1.0 - smoothstep(0.35,1.6,costa);
	vec3 pedra = texture(leito, (mundo + 0.2 * onda) / 4.4).rgb;
	vec3 fundo = mix(vec3(0.13,0.41,0.44), vec3(0.29,0.64,0.64), 0.55 + onda.y);
	vec3 cor = mix(fundo, vec3(0.12,0.32,0.33) + pedra * 0.19, raso);
	cor *= mix(0.54,1.0,smoothstep(0.24,0.69,costa));
	float risco = texture(ruido, mundo * vec2(0.18,1.24) + onda * 0.21 - vec2(t*0.04,t*0.11)).r;
	float reflexo = 0.60 * smoothstep(0.71,0.87,risco) * (0.55 + onda.y);
	float espuma = faixa(costa - 0.56 - 0.05*sin(t + mundo.y),0.015);
	ALBEDO = cor + vec3(0.50,0.63,0.59) * intensidade * (reflexo + espuma * smoothstep(0.30,0.64,risco));
}
