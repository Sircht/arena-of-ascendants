// CÚPULA DA VIGÍLIA (assets/mori/efeitos/jardim.gd): redoma de luz morna quase invisível no meio e acesa na beira,
// para não esconder quem está dentro. Veios sobem devagar, como calor de vela.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;

uniform vec3 cor : source_color = vec3(1.0, 0.8, 0.48);
uniform float tempo = 0.0;
uniform float forca = 1.0;

varying float alto;

void vertex() {
	alto = VERTEX.y;
}

void fragment() {
	float beira = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	float a = UV.x * 6.28318;
	float veio = smoothstep(0.55, 1.0, sin(a * 9.0 + sin(alto * 7.0 - tempo * 1.4) * 1.3) * 0.5 + 0.5);
	float pe = pow(clamp(1.0 - alto * 1.6, 0.0, 1.0), 2.0);
	ALBEDO = cor;
	ALPHA = clamp((beira * 0.42 + veio * pe * 0.16 + pe * 0.07) * forca, 0.0, 1.0);
}
