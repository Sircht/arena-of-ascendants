shader_type spatial;
// Fundo do Duelo Real: o céu de tempestade com o eclipse, colado na tela e atrás de tudo. As nuvens se mexem devagar e
// a coroa do eclipse pulsa; o disco preto fica parado.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D ceu : source_color, filter_linear, repeat_disable;
uniform float proporcao = 1.7778;       // largura sobre altura da tela
uniform float descer = 0.035;             // quanto o céu desce, em alturas da pintura (o placar cobre o alto da tela)
const vec2 ECLIPSE = vec2(0.5, 0.113);  // centro do disco na pintura
const float DISCO = 0.0835;             // raio do disco, em alturas da pintura

void vertex() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	POSITION = vec4(VERTEX.xy * 2.0, -0.999999, 1.0);      // o mais longe que cabe
#else
	POSITION = vec4(VERTEX.xy * 2.0, 0.000001, 1.0);
#endif
}

void fragment() {
	// a pintura é 16:9: cobre a tela inteira presa pelo alto
	vec2 p = vec2((SCREEN_UV.x - 0.5) * proporcao, SCREEN_UV.y) / max(1.0, proporcao / 1.7778);
	vec2 uv = vec2(p.x / 1.7778 + 0.5, p.y - descer);
	uv.y = abs(uv.y);
	vec2 d = (uv - ECLIPSE) * vec2(1.7778, 1.0);
	float r = length(d);
	float solto = smoothstep(DISCO * 1.5, DISCO * 4.0, r);
	vec2 vento = vec2(sin(uv.y * 9.0 + TIME * 0.35) + sin(uv.y * 17.0 - uv.x * 6.0 + TIME * 0.5), cos(uv.x * 11.0 + TIME * 0.4)) * 0.006;
	vec3 c = texture(ceu, clamp(uv + vento * solto, 0.002, 0.998)).rgb;
	float volta = atan(d.y, d.x);
	float raios = 0.6 + 0.4 * sin(volta * 7.0 + TIME * 0.9) * sin(volta * 3.0 - TIME * 0.6);
	c += vec3(1.0, 0.10, 0.04) * exp(-max(0.0, r - DISCO) * 26.0) * smoothstep(DISCO * 0.97, DISCO * 1.03, r) * (0.35 + 0.35 * raios);
	c *= mix(1.0, 0.62, smoothstep(0.30, 0.85, p.y));      // escurece embaixo: quem manda ali é o chão
	ALBEDO = c * vec3(0.52, 0.60, 0.62);
}
