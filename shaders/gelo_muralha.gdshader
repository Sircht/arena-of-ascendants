shader_type spatial;
render_mode unshaded, shadows_disabled;
// Cristal da parede do Boreas. Dado por cristal: x = quanto rachou (0 a 1), y = clarão da pancada.
uniform sampler2D rachadura : repeat_enable, filter_linear_mipmap;
uniform vec3 escuro : source_color = vec3(0.05, 0.16, 0.42);
varying vec3 local;
varying vec2 dado;

vec3 linear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, vec3(lessThan(c, vec3(0.04045)))); }

void vertex() {
	local = VERTEX;
	dado = INSTANCE_CUSTOM.xy;
	if (!OUTPUT_IS_SRGB) { COLOR.rgb = linear(COLOR.rgb); }
}

void fragment() {
	vec3 cor = COLOR.rgb;
	// veios claros de sempre e, conforme apanha, rachaduras escuras cada vez mais largas
	float v = texture(rachadura, vec2(local.x + local.z, local.y * 1.4) * 0.8).r;
	cor = mix(cor, vec3(1.0), smoothstep(0.72, 0.95, v) * 0.22 * (1.0 - dado.x));
	float corte = mix(0.13, 0.34, dado.x);   // as linhas escuras da textura são as rachaduras
	cor = mix(cor, escuro, (1.0 - smoothstep(corte, corte + 0.07, v)) * step(0.02, dado.x) * 0.9);
	ALBEDO = mix(cor, vec3(1.0), dado.y * 0.75);
}
