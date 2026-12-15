shader_type spatial;
render_mode specular_disabled;

uniform sampler2D laje : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D desgaste : filter_linear_mipmap, repeat_enable;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local.xz;
	float r = length(p);
	float tinta = texture(desgaste, p * 0.23).g;
	float valor = texture(laje, p * 0.18 + 0.024 * tinta).g;
	float junta = 1.0 - smoothstep(0.31,0.47,valor);
	float ouro = smoothstep(0.09,0.21,COLOR.r - COLOR.b);
	// O fundo rebaixado permanece escuro sob os raios esculpidos.
	float topo = smoothstep(0.013,0.045,local.y);
	vec3 calcario = vec3(0.53,0.48,0.40) * (0.57 + 0.51 * COLOR.b);
	vec3 pedra = mix(calcario,vec3(0.90,0.60,0.24),ouro);
	pedra *= 0.43 + 0.72 * valor + 0.34 * tinta;
	ALBEDO = mix(vec3(0.19,0.16,0.15),pedra,topo);
	float filete = 1.0 - smoothstep(0.0,0.075,min(abs(r-2.35),abs(r-4.19)));
	float fissura = junta * smoothstep(0.38,0.64,tinta);
	EMISSION = vec3(1.0,0.53,0.13) * (0.90 * fissura + 0.40 * filete) * topo;
	ROUGHNESS = 0.94;
}
