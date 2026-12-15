// Zona Juízo Celestial: parede cilíndrica violeta com topo vivo fluindo para cima.
// Um único draw call, sem textura e sem partícula. O anel dourado do chão é outro
// mesh simples em arena3d/jogo_base.gd. A regra circular mora em main.gd.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform float urgencia : hint_range(0.0, 1.0) = 0.0;
uniform float fechando : hint_range(0.0, 1.0) = 0.0;
uniform float altura = 5.4;
uniform float opacidade_media = 0.28;
uniform float opacidade_maxima = 0.65;

varying float h;
varying float angulo;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 3.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	h = clamp(VERTEX.y / altura + 0.5, 0.0, 1.0);
	angulo = UV.x * 6.2831853;
}

void fragment() {
	// Coordenadas no círculo evitam costura no encontro do cilindro.
	vec2 volta = vec2(cos(angulo), sin(angulo));
	float t = TIME;
	float fluxo = fbm(volta * 7.0 + vec2(0.0, h * 2.4 - t * 0.42));
	float fluxo_fino = fbm(volta * 15.0 + vec2(3.7, h * 4.2 - t * 0.68));
	float colunas = smoothstep(0.38, 0.86, fluxo * 0.72 + fluxo_fino * 0.48);

	// Topo irregular e vivo: a parede dissolve em línguas de energia, nunca em corte reto.
	float topo = 0.78 + 0.20 * fbm(volta * 5.0 + vec2(9.1, -t * 0.24));
	float dissolve = 1.0 - smoothstep(topo - 0.28, topo, h);

	float pulso = 0.92 + 0.08 * sin(t * 6.2831853 * 1.05);
	float corpo = mix(0.18, 0.06, h);
	float alfa = (corpo + colunas * mix(0.20, 0.11, h)) * dissolve;
	alfa *= pulso * (opacidade_media / 0.28) * (1.0 + fechando * 0.28 + urgencia * 0.12);
	if (!FRONT_FACING) {
		alfa *= 0.45;
	}

	vec3 violeta_fundo = vec3(0.16, 0.05, 0.38);
	vec3 violeta_vivo = vec3(0.48, 0.20, 0.96);
	vec3 celeste = vec3(0.72, 0.48, 1.0);
	vec3 cor = mix(violeta_fundo, violeta_vivo, colunas);
	cor = mix(cor, celeste, smoothstep(0.55, 1.0, h) * 0.45);

	// Pé branco e dourado contínuo onde a parede encontra o anel do chão.
	float pe = 1.0 - smoothstep(0.0, 0.055, h);
	cor = mix(cor, vec3(1.0, 0.82, 0.38), pe * 0.85);
	alfa = max(alfa, pe * opacidade_maxima);

	ALBEDO = cor;
	ALPHA = clamp(alfa, 0.0, opacidade_maxima);
	EMISSION = cor * (0.55 + fechando * 0.55 + pe * 2.2);
}
