shader_type spatial;
// Papel picado e estrelas de ouro da linha Grand Circus (arena3d/confete_3d.gd). COLOR = cor do papel.
// INSTANCE_CUSTOM: x = idade de 0 a 1, y = 1 para estrela de quatro pontas.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

varying vec2 dado;
varying vec3 tinta;

void vertex() {
	dado = INSTANCE_CUSTOM.xy;
	tinta = COLOR.rgb;
	VERTEX *= 1.0 - smoothstep(0.72, 1.0, dado.x);      // some encolhendo, sem ficar transparente
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	vec3 c = tinta * (FRONT_FACING ? 1.0 : 0.62);       // o avesso do papel é mais escuro: pisca ao girar
	if (dado.y > 0.5) {
		float d = sqrt(p.x) + sqrt(p.y);
		if (d > 1.0) { discard; }
		c = mix(vec3(1.0, 0.98, 0.88), tinta, smoothstep(0.35, 0.85, d));
	} else if (p.x > 0.62) {
		discard;                                        // tira de papel, mais comprida que larga
	}
	ALBEDO = c;
	ALPHA = 1.0;
}
