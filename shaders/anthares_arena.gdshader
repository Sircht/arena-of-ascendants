shader_type spatial;
// Chão do Duelo Real: mármore vermelho com a estrela de ouro. É feito de lajes soltas (arena3d/anthares_arena_3d.gd):
// quando as lanças fecham, as lajes que ficaram de fora se quebram e caem no vazio.
render_mode cull_disabled, ambient_light_disabled, specular_disabled, fog_disabled;

uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float medida = 11.9;    // raio da pintura, em metros
uniform float beira = 12.5;     // até onde o chão ainda está de pé
uniform float anel = 11.0;
varying vec2 no_chao;
varying float queda;
varying float lado;

void vertex() {
	no_chao = VERTEX.xz;
	lado = step(0.5, UV2.x) * (0.4 + 0.6 * step(-0.1, VERTEX.y));
	// CUSTOM0 = centro da laje (x, z) e a sorte dela
	float r = length(CUSTOM0.xy);
	queda = max(0.0, r + CUSTOM0.z * 0.9 - beira);
	vec3 c = vec3(CUSTOM0.x, 0.0, CUSTOM0.y);
	vec3 v = VERTEX - c;
	float g = queda * (0.35 + CUSTOM0.z * 0.5);
	vec2 e = normalize(CUSTOM0.xy + vec2(0.001));
	float s = sin(g);
	v.y += dot(v.xz, e) * -s;
	v *= max(0.0, 1.0 - queda * 0.16);
	VERTEX = c + v + vec3(e.x * queda * 0.25, -queda * queda * 0.9, e.y * queda * 0.25);
}

void fragment() {
	if (queda > 5.5) {
		discard;
	}
	float d = length(no_chao);
	vec3 c = texture(pintura, no_chao / (medida * 2.0) + 0.5).rgb;
	c = mix(vec3(dot(c, vec3(0.4, 0.4, 0.2))), c, 0.86) * vec3(1.32, 1.08, 1.10);
	float ouro = smoothstep(0.10, 0.30, c.g - c.b * 0.6);
	// o eclipse se deita no mármore: risca de luz do fundo até o meio, e o brilho do céu na borda de trás
	float onda = 0.75 + 0.25 * sin(no_chao.y * 3.1 + TIME * 1.4) * sin(no_chao.y * 7.3 - TIME);
	float risca = exp(-pow(no_chao.x / (0.34 + 0.05 * (no_chao.y + 11.0)), 2.0)) * smoothstep(7.0, -11.5, no_chao.y);
	vec3 brilho = vec3(1.0, 0.085, 0.035) * risca * onda * (0.42 + c.r * 1.6);
	brilho += vec3(0.20, 0.010, 0.008) * smoothstep(1.0, -12.0, no_chao.y) * (0.15 + c.r);
	// calor das correntes dos dois lados do limite, e o limite em si
	brilho += c * vec3(1.1, 0.42, 0.16) * exp(-abs(d - anel) * 1.5);
	float limite = abs(d - anel);
	brilho += vec3(1.0, 0.30, 0.07) * (smoothstep(0.07, 0.02, limite) * 0.75 + exp(-limite * 5.0) * 0.12);
	// laje que cai: a quebra acende e ela some no escuro
	float solta = smoothstep(0.0, 0.25, queda);
	brilho = mix(brilho, vec3(0.16, 0.012, 0.006) * exp(-queda * 1.2), solta);
	c *= mix(1.0, 0.30, smoothstep(0.0, 2.0, queda));
	if (lado > 0.0) {
		c = vec3(0.11, 0.022, 0.024) * lado;
		brilho = vec3(0.75, 0.09, 0.03) * lado * 0.05;
	}
	ALBEDO = c;
	EMISSION = brilho + c * ouro * vec3(0.10, 0.08, 0.04);
}

void light() {
	// a cor é da pintura; da luz só interessa a sombra dos lutadores e das lanças
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += LIGHT_COLOR.r > LIGHT_COLOR.g * 1.5 ? vec3(mix(0.42, 1.0, ATTENUATION)) : vec3(0.0);
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * 0.25;
	}
}
