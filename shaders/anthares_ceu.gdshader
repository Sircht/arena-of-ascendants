shader_type spatial;
// Fundo do Duelo Real: as mesmas nuvens pintadas que ficam embaixo das ilhas do jogo, ao entardecer, com o eclipse por
// cima. Colado na tela e atrás de tudo. O disco fica parado; a coroa e as nuvens se mexem devagar.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D nuvens : source_color, filter_linear_mipmap, repeat_enable;
uniform float proporcao = 1.7778;       // largura sobre altura da tela
uniform vec2 eclipse = vec2(0.0, 0.15);   // centro do disco, em alturas da tela (x a partir do meio)
uniform float disco = 0.085;
uniform vec2 desvia = vec2(0.0);         // paralaxe, em alturas da tela

void vertex() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	POSITION = vec4(VERTEX.xy * 2.0, -0.999999, 1.0);      // o mais longe que cabe
#else
	POSITION = vec4(VERTEX.xy * 2.0, 0.000001, 1.0);
#endif
}

void fragment() {
	vec2 p = vec2((SCREEN_UV.x - 0.5) * proporcao, SCREEN_UV.y);
	vec2 d = p - eclipse - desvia;
	float r = length(d);
	// as nuvens giram em volta do eclipse
	float g = 0.55 / (0.35 + r) + TIME * 0.012;
	vec2 q = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * d;
	float n = dot(texture(nuvens, q * 0.62 + vec2(0.52, 0.47)).rgb, vec3(0.30, 0.45, 0.25));
	n = smoothstep(0.02, 0.62, n);
	float calor = exp(-max(0.0, r - disco) * 2.6);
	vec3 frio = mix(vec3(0.045, 0.028, 0.10), vec3(0.27, 0.17, 0.42), n);
	vec3 quente = mix(vec3(0.26, 0.04, 0.09), vec3(1.0, 0.36, 0.16), n);
	vec3 c = mix(frio, quente, calor);
	// coroa em três tons de corte seco, como o fogo do jogo
	float volta = atan(d.y, d.x);
	float lingua = 0.5 + 0.22 * sin(volta * 9.0 + TIME * 0.8) + 0.16 * sin(volta * 17.0 - TIME * 1.1) + 0.12 * sin(volta * 5.0 - TIME * 0.5);
	float fora = (r - disco) / (disco * (0.16 + 0.42 * lingua));
	c = mix(c, vec3(0.78, 0.10, 0.06), smoothstep(1.06, 0.98, fora));
	c = mix(c, vec3(1.0, 0.42, 0.12), smoothstep(0.62, 0.55, fora));
	c = mix(c, vec3(1.0, 0.86, 0.52), smoothstep(0.26, 0.20, fora));
	c = mix(c, vec3(0.055, 0.025, 0.07), smoothstep(disco * 1.005, disco * 0.985, r));
	ALBEDO = c;
}
