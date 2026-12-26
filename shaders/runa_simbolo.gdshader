shader_type spatial;
// Símbolo aceso da runa. Durante a captura a cor de quem canaliza sobe de baixo para cima, com a frente clara.
uniform vec3 cor : source_color = vec3(0.86, 0.88, 0.95);
uniform vec3 cor_nova : source_color = vec3(0.4, 0.7, 1.0);
uniform float forca = 1.0;
uniform float k : hint_range(0.0, 1.0) = 0.0;
uniform float pe_m = 1.15;      // altura do mundo onde o símbolo começa e acaba
uniform float topo_m = 2.45;
varying float alto;

void vertex() {
	alto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float nivel = mix(pe_m, topo_m, k);
	float subiu = step(0.001, k) * (1.0 - smoothstep(nivel - 0.03, nivel + 0.03, alto));
	float frente = step(0.001, k) * smoothstep(0.16, 0.0, abs(alto - nivel));
	vec3 c = mix(mix(cor, cor_nova, subiu), vec3(1.0), frente * 0.8);
	ALBEDO = mix(c, c * 0.6, subiu);
	EMISSION = c * mix(forca, 0.9, subiu) + vec3(frente);
}
