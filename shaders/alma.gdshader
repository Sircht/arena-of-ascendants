shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;
// Corpo de alma da skin Coveiro Espectral do Boreas: miolo translúcido e beira acesa.
// Serve para as almas da ult (assets/mag/efeitos/cova_das_almas.gd) e para o vulto do Shift (arena3d/boreas_espectral_3d.gd).
uniform vec3 cor : source_color = vec3(0.16, 0.72, 0.62);
uniform vec3 beira : source_color = vec3(0.78, 1.0, 0.93);
uniform float opacidade = 0.7;
uniform float tempo = 0.0;
uniform float balanco = 0.0;       // quanto a cauda ondula (0 = corpo parado)
uniform float some_no_pe = 0.0;    // altura em que a cauda já está inteira (0 = não some)
varying float alto;

void vertex() {
	alto = VERTEX.y;
	if (balanco > 0.0) {
		float solto = 1.0 - smoothstep(0.0, 0.7, VERTEX.y);
		float fase = tempo * 3.0 + VERTEX.y * 9.0 + float(INSTANCE_ID) * 2.1;
		VERTEX.x += sin(fase) * balanco * solto;
		VERTEX.z += cos(fase * 0.8) * balanco * 0.6 * solto;
	}
}

void fragment() {
	float b = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	b = smoothstep(0.35, 0.85, b);
	float pe = some_no_pe > 0.0 ? smoothstep(0.02, some_no_pe, alto) : 1.0;
	ALBEDO = mix(cor, beira, b);
	ALPHA = clamp(opacidade * mix(0.62, 1.0, b) * pe, 0.0, 1.0);
}
