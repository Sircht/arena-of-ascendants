shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled;

// Vegetacao nova (Quaternius) repintada no estilo do mapa: o recorte da folha
// vem da textura original do pack, a cor vem da textura pintada do jogo
// (moita_pintada/copa_pintada) posterizada em blocos grandes de sombra, base
// e luz. Paleta em data/mapa_visual.json, bloco "vegetacao_pintada".
uniform sampler2D tex_recorte : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_pintada : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 cor_sombra : source_color = vec4(0.07, 0.23, 0.14, 1.0);
uniform vec4 cor_base : source_color = vec4(0.16, 0.45, 0.20, 1.0);
uniform vec4 cor_luz : source_color = vec4(0.55, 0.78, 0.30, 1.0);
uniform float escala_bloco : hint_range(0.05, 1.0) = 0.32;
uniform float usa_recorte : hint_range(0.0, 1.0) = 1.0;
uniform float mantem_cor : hint_range(0.0, 1.0) = 0.0;
uniform float alfa_fade : hint_range(0.0, 1.0) = 1.0;
instance uniform float variacao = 0.0;

varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 amostra_pintada() {
	vec3 pesos = pow(abs(normal_mundo), vec3(4.0));
	pesos /= max(0.001, pesos.x + pesos.y + pesos.z);
	vec3 cx = texture(tex_pintada, mundo.zy * escala_bloco).rgb;
	vec3 cy = texture(tex_pintada, mundo.xz * escala_bloco).rgb;
	vec3 cz = texture(tex_pintada, mundo.xy * escala_bloco).rgb;
	return cx * pesos.x + cy * pesos.y + cz * pesos.z;
}

void fragment() {
	vec4 original = texture(tex_recorte, UV);
	if (usa_recorte > 0.5 && original.a < 0.5) {
		discard;
	}
	vec3 pintada = amostra_pintada();
	float lum = dot(pintada, vec3(0.299, 0.587, 0.114));
	// blocos grandes: 4 degraus de pincelada, sem folha detalhada realista
	float degrau = floor(clamp(lum, 0.0, 0.999) * 4.0) / 3.0;
	// topo mais claro, base em sombra, como a copa e a moita do kit
	float altura = clamp(UV.y, 0.0, 1.0);
	float tom = clamp(degrau * 0.78 + (1.0 - altura) * 0.22 + variacao, 0.0, 1.0);
	vec3 cor = tom < 0.5
		? mix(cor_sombra.rgb, cor_base.rgb, tom * 2.0)
		: mix(cor_base.rgb, cor_luz.rgb, (tom - 0.5) * 2.0);
	// flor mantem a cor propria, so recebe a sombra pintada em blocos
	cor = mix(cor, original.rgb * (0.55 + 0.65 * degrau), mantem_cor);
	// contorno escuro na borda do recorte, leitura de adesivo pintado
	float borda = 0.0;
	if (usa_recorte > 0.5) {
		vec2 passo = vec2(1.5) / vec2(textureSize(tex_recorte, 0));
		float vizinho = min(
			min(texture(tex_recorte, UV + vec2(passo.x, 0.0)).a, texture(tex_recorte, UV - vec2(passo.x, 0.0)).a),
			min(texture(tex_recorte, UV + vec2(0.0, passo.y)).a, texture(tex_recorte, UV - vec2(0.0, passo.y)).a));
		borda = 1.0 - smoothstep(0.35, 0.85, vizinho);
	}
	cor = mix(cor, cor_sombra.rgb * 0.55, borda * 0.65);
	// luz de borda suave no topo, coerente com o brilho dos personagens
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	cor += cor_luz.rgb * fresnel * 0.18;
	ALBEDO = cor;
	ALPHA = alfa_fade;
	ROUGHNESS = 0.95;
	SPECULAR = 0.0;
}
