shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Máscara licenciada recolorida por herói. idade 0..1 controla revelação,
// erosão e dissipação. Flipbook opcional em grade, usado na explosão.
uniform sampler2D mascara : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cor : source_color = vec4(1.0, 0.55, 0.15, 1.0);
uniform vec4 nucleo : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform float idade : hint_range(0.0, 1.0) = 0.0;
uniform float intensidade = 1.12;
uniform vec2 grade = vec2(1.0, 1.0);
uniform float quadros = 1.0;
uniform float varredura = 0.0;
uniform float colorido = 0.0;  // 1 = usa a cor da textura (atlas Codex)
uniform float fade = 1.0;      // 0 = quadros ja dissipam sozinhos

void fragment() {
	vec2 uv = UV;
	if (quadros > 1.5) {
		float quadro = floor(min(idade, 0.999) * quadros);
		vec2 celula = vec2(mod(quadro, grade.x), floor(quadro / grade.x));
		uv = (celula + UV) / grade;
	}
	vec4 tex = texture(mascara, uv);
	float lum = max(max(tex.r, tex.g), tex.b);
	float m = max(tex.a, lum);
	// Forma grande e limpa: corta a lama realista e mantém borda legível.
	m = smoothstep(0.08, 0.62, m);
	float frente = mix(0.25, 1.2, idade);
	float revelado = varredura > 0.5 ? 1.0 - smoothstep(frente - 0.22, frente, UV.x) : 1.0;
	float nasce = smoothstep(0.0, 0.12, idade);
	float some = 1.0 - smoothstep(0.55, 1.0, idade);
	float alpha = m * revelado * nasce * mix(1.0, some, fade) * cor.a;
	if (colorido > 0.5) {
		alpha = tex.a * revelado * nasce * mix(1.0, some, fade) * cor.a;
	}
	if (alpha < 0.004) {
		discard;
	}
	float centro = smoothstep(0.72, 0.98, m) * 0.72;
	vec3 rgb = mix(mix(cor.rgb, nucleo.rgb, centro), tex.rgb, colorido) * intensidade;
	ALBEDO = rgb;
	ALPHA = alpha;
	EMISSION = rgb * alpha;
}
