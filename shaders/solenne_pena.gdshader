shader_type spatial;
// Pena em chamas da skin Arauto da Fênix (arena3d/solenne_fenix_3d.gd): acesa, depois brasa que se desfaz pela ponta.
// INSTANCE_CUSTOM: x = idade de 0 a 1, y = sorte da pena, z = 1 para cinza (morte).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform sampler2D desenho : filter_linear_mipmap, repeat_disable;
uniform vec3 fundo : source_color = vec3(0.42, 0.05, 0.03);
uniform vec3 cor : source_color = vec3(1.0, 0.42, 0.07);
uniform vec3 nucleo : source_color = vec3(1.0, 0.92, 0.58);
varying vec3 dado;

void vertex() {
	dado = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	vec4 t = texture(desenho, UV);
	float n = ch_ruido(UV * 7.0 + dado.y * 31.0) * 0.7 + (1.0 - UV.y) * 0.3;
	float resta = n - smoothstep(0.45, 1.0, dado.x) * 1.05;
	if (t.a < 0.3 || resta < 0.0) { discard; }
	float tom = clamp((t.r - 0.45) * 1.8, 0.0, 1.0) * (1.0 - smoothstep(0.25, 0.8, dado.x) * 0.75);
	vec3 c = tom > 0.62 ? nucleo : (tom > 0.3 ? cor : (tom > 0.12 ? mix(fundo, cor, 0.5) : fundo));
	c = mix(c, mix(vec3(0.13, 0.11, 0.11), vec3(0.36, 0.32, 0.31), step(0.4, tom)), dado.z);
	// a beira que está queimando fica acesa
	c = mix(c, mix(cor, nucleo, step(resta, 0.05)), step(resta, 0.12) * step(0.45, dado.x));
	ALBEDO = c;
	ALPHA = 1.0;
}
