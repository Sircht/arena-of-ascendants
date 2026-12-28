shader_type spatial;
// Esfera do Desvio e onda da Suspensão: casca de luz com beira acesa e redemoinho por dentro. Uma malha só, sem textura.
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 cor : source_color = vec4(0.05, 0.16, 0.85, 1.0);
uniform vec4 beira : source_color = vec4(1.0, 0.84, 0.45, 1.0);
uniform float forca = 1.0;
varying vec3 p;

void vertex() {
	p = VERTEX;
	VERTEX *= 1.0 + 0.05 * sin(TIME * 17.0 + VERTEX.y * 9.0);
}

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float a = atan(p.z, p.x);
	float faixa = smoothstep(0.55, 1.0, sin(a * 3.0 + p.y * 7.0 - TIME * 11.0));
	ALBEDO = mix(cor.rgb * (0.5 + faixa * 1.4) + vec3(0.25, 0.45, 0.9) * faixa * 0.5, beira.rgb, smoothstep(0.35, 0.75, f));
	ALPHA = clamp(0.55 + faixa * 0.3 + f, 0.0, 1.0) * forca;
}
