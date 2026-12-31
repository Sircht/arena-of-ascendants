shader_type spatial;
// Fogo vivo da lança: a máscara, o veio quente e as brasas correm juntos, sem uma casca sólida.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 carmim : source_color = vec3(0.78, 0.035, 0.025);
uniform vec3 brasa : source_color = vec3(1.0, 0.25, 0.045);
uniform vec3 ouro : source_color = vec3(1.0, 0.72, 0.24);
uniform vec3 claro : source_color = vec3(1.0, 0.94, 0.69);
uniform float relogio = 0.0;
uniform float fase = 0.0;
uniform float forca : hint_range(0.0, 1.0) = 0.0;
uniform float nivel : hint_range(0.0, 3.0) = 0.0;

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1.0, 0.0)), f.x),
		mix(sorte(i + vec2(0.0, 1.0)), sorte(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float v = clamp((UV.y - 0.055) / 0.87, 0.0, 1.0);
	float t = relogio * (2.5 + nivel * 0.17) + fase;
	float n = ruido(vec2(x * 3.2, v * 7.4 - t));
	float n2 = ruido(vec2(x * 7.0 + 13.0, v * 13.0 - t * 1.65));
	float nasce = smoothstep(0.035, 0.14, UV.y);
	float ponta = 1.0 - smoothstep(0.74, 0.98, UV.y);
	float eixo = (sin(v * 13.0 - t * 2.2) * 0.065 + (n - 0.5) * 0.15) * smoothstep(0.04, 0.55, v);
	// Línguas de comprimentos e larguras diferentes, indo da guarda à ponta.
	float largura = (0.33 + 0.21 * sin(v * 3.14159)) * pow(max(0.0, 1.0 - v), 0.36);
	largura *= 0.72 + 0.50 * n + 0.24 * n2;
	float lateral = abs(x - eixo) / max(largura, 0.025);
	float erosao = (n2 - 0.5) * 0.32 + (n - 0.5) * 0.24;
	float chama = 1.0 - smoothstep(0.65, 1.10, lateral + erosao);
	float halo = (1.0 - smoothstep(0.75, 1.80, lateral)) * 0.19;
	// Recorte interno deixa o metal aparecer e cria um fio quente irregular, não uma faixa amarela chapada.
	float veios = 0.5 + 0.5 * sin(v * 28.0 - t * 4.0 + x * 6.0 + n * 3.0);
	float quente = (1.0 - smoothstep(0.03, 0.64, lateral)) * (0.45 + 0.55 * veios);
	float nervo = (1.0 - smoothstep(0.035, 0.30, lateral)) * (0.5 + 0.5 * n2);
	vec3 c = mix(carmim, brasa, clamp(chama * 0.84 + n * 0.14, 0.0, 1.0));
	c = mix(c, ouro, quente);
	c = mix(c, claro, nervo * (0.48 + 0.12 * nivel));
	float centro = 1.0 - smoothstep(0.09, 0.34, lateral);
	float transparencia_metal = mix(1.0, 0.38, centro * (1.0 - smoothstep(0.34, 0.57, v)));
	float a = max(halo, chama * (0.68 + 0.25 * quente) * transparencia_metal) * nasce * ponta;

	// Pontos de brasa que nascem nas laterais e se alongam para a ponta. Sem emissor ou luz extra.
	vec2 grade = vec2(UV.x * 8.0, UV.y * 11.0 - t * 1.7);
	vec2 cel = floor(grade);
	vec2 f = fract(grade);
	float r = sorte(cel + vec2(6.0, 17.0));
	vec2 p = vec2(0.25 + 0.5 * r, 0.5);
	float centelha = 1.0 - smoothstep(0.09, 0.23, length((f - p) * vec2(2.8, 0.75)));
	centelha *= step(0.83 - nivel * 0.035, r) * smoothstep(0.27, 0.48, abs(x)) * (1.0 - smoothstep(0.70, 0.96, abs(x)));
	centelha *= smoothstep(0.12, 0.26, UV.y) * (1.0 - smoothstep(0.85, 0.98, UV.y));
	c = mix(c, claro, centelha * 0.9);
	ALBEDO = c;
	ALPHA = max(a, centelha * 0.85) * forca;
}
