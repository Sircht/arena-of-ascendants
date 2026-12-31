shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Pocao de Midas: ouro liquido sobe pelo corpo, petrifica, quebra em placas.
// Camada sobre o modelo: onde nao ha ouro, o personagem aparece normal.
uniform float altura_frente : hint_range(-0.2, 3.4) = -0.2;
uniform float quebra : hint_range(0.0, 1.0) = 0.0;
uniform float pulso : hint_range(0.0, 1.0) = 0.0;
uniform float tempo = 0.0;
uniform vec4 cor_ouro_escuro : source_color = vec4(0.74, 0.43, 0.06, 1.0);
uniform vec4 cor_ouro : source_color = vec4(1.0, 0.73, 0.18, 1.0);
uniform vec4 cor_ouro_claro : source_color = vec4(1.0, 0.86, 0.42, 1.0);
uniform vec4 cor_borda : source_color = vec4(1.0, 0.72, 0.22, 1.0);

varying vec3 pos_mundo;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.17, 0.13));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		v += a * ruido(p);
		p *= 2.13;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ondulacao = (fbm(pos_mundo * vec3(3.2, 1.4, 3.2) + vec3(0.0, -tempo * 0.35, 0.0)) - 0.5) * 0.42;
	float frente = altura_frente + ondulacao;
	float ouro = smoothstep(frente + 0.035, frente - 0.035, pos_mundo.y);
	float borda = (1.0 - smoothstep(0.0, 0.085, abs(pos_mundo.y - frente)))
		* step(-0.05, altura_frente) * (1.0 - step(3.05, altura_frente));
	vec3 pr = vec3(pos_mundo.x * 0.8 - pos_mundo.y * 0.6, pos_mundo.x * 0.6 + pos_mundo.y * 0.8, pos_mundo.z * 0.9 + pos_mundo.x * 0.35);
	float celula = hash(floor(pr * 5.5));
	float placa_caida = step(celula, quebra * 1.08);
	if (ouro > 0.5 && placa_caida > 0.5 && quebra > 0.001) {
		ouro = 0.0;
	}
	float fratura = (1.0 - smoothstep(0.0, 0.07, abs(celula - quebra * 1.08))) * step(0.001, quebra) * (1.0 - step(0.98, quebra));
	if (ouro < 0.01 && borda < 0.01 && fratura < 0.01) {
		discard;
	}
	float veios = fbm(pos_mundo * 9.0 + vec3(0.0, tempo * 0.12, 0.0));
	vec3 cor = mix(cor_ouro_escuro.rgb, cor_ouro.rgb, clamp(veios * 1.25, 0.0, 1.0));
	cor = mix(cor, cor_ouro_claro.rgb, smoothstep(0.62, 0.95, veios) * 0.55);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = cor;
	ALPHA = clamp(max(ouro, max(borda, fratura)), 0.0, 1.0);
	METALLIC = 0.92;
	ROUGHNESS = 0.30 - 0.10 * veios;
	SPECULAR = 0.85;
	EMISSION = cor_borda.rgb * borda * 1.35
		+ cor_ouro_claro.rgb * fresnel * ouro * (0.28 + 0.38 * pulso)
		+ cor_borda.rgb * fratura * 0.55;
}
