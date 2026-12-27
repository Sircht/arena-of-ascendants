shader_type spatial;
// Esfera de luz na palma da mão rúnica: miolo claro, beira acesa e névoa que gira devagar por dentro.
// Na captura a cor de quem canaliza chega nela por último, depois de subir pela mão.
render_mode unshaded;

uniform vec3 cor : source_color = vec3(0.86, 0.88, 0.95);
uniform vec3 cor_nova : source_color = vec3(0.4, 0.7, 1.0);
uniform float forca = 1.0;
uniform float k : hint_range(0.0, 1.0) = 0.0;
uniform float pe_m = 0.1;
uniform float topo_m = 3.25;
varying vec3 p;
varying float alto;

void vertex() {
	p = normalize(VERTEX);
	alto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float nivel = mix(pe_m, topo_m, k);
	float subiu = step(0.001, k) * (1.0 - smoothstep(nivel - 0.04, nivel + 0.04, alto));
	vec3 c = mix(cor, cor_nova, subiu);
	float beira = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float nevoa = sin(p.x * 5.0 + TIME * 0.7 + 2.0 * sin(p.y * 4.0 - TIME * 0.5)) * sin(p.z * 6.0 - TIME * 0.6 + p.y * 3.0);
	ALBEDO = mix(c * 0.55, mix(c, vec3(1.0), 0.45), clamp(beira * 1.2 + 0.28 * nevoa, 0.0, 1.0)) * (0.75 + 0.35 * min(forca, 3.0));
}
