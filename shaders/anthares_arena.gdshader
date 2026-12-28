shader_type spatial;
// Chão do Duelo Real: a mesma pedra entalhada do mapa, escura, com a estrela vermelha embutida. É feito de lajes soltas (arena3d/anthares_arena_3d.gd):
// quando as lanças fecham, as lajes que ficaram de fora se quebram e caem no vazio.
render_mode cull_disabled, specular_disabled, fog_disabled;

uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float medida = 11.9;    // raio da pintura, em metros
uniform vec3 tinta = vec3(1.02, 0.98, 0.88);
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
	vec4 t = texture(pintura, no_chao / (medida * 2.0) + 0.5);
	vec3 c = mix(vec3(dot(t.rgb, vec3(0.35, 0.45, 0.20))), t.rgb, 0.80) * tinta;
	// brasa nas juntas: vem do alfa da pintura e acende mais perto do fogo das correntes
	float junta = 1.0 - t.a;
	float perto = exp(-abs(d - anel) * 0.9);
	float pulso = 0.8 + 0.2 * sin(TIME * 1.7 + no_chao.x * 0.6 + no_chao.y * 0.4);
	vec3 brilho = mix(vec3(0.75, 0.10, 0.02), vec3(1.0, 0.50, 0.12), junta) * junta * pulso * (0.55 + perto);
	brilho += c * vec3(1.0, 0.36, 0.12) * perto * 0.55;
	float limite = abs(d - anel);
	brilho += vec3(1.0, 0.30, 0.07) * smoothstep(0.07, 0.03, limite) * 0.8;
	// laje que cai: a quebra acende e ela some no escuro
	float solta = smoothstep(0.0, 0.25, queda);
	brilho = mix(brilho, vec3(0.16, 0.012, 0.006) * exp(-queda * 1.2), solta);
	c *= mix(1.0, 0.30, smoothstep(0.0, 2.0, queda));
	if (lado > 0.0) {
		c = vec3(0.20, 0.15, 0.21) * lado;
		brilho = vec3(0.75, 0.09, 0.03) * lado * 0.05;
	}
	ALBEDO = c;
	EMISSION = brilho;
	ROUGHNESS = 0.95;
}
