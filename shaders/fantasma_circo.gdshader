shader_type spatial;
// Acrobata fantasma da skin Grand Circus do Mori (assets/mori/efeitos/fantasmas.gd): figura sempre de frente para a câmera.
// COLOR = cor e força. INSTANCE_CUSTOM: x = lado para onde voa (-1 esquerda, 1 direita), y = tempo da cauda.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D figura : source_color, filter_linear_mipmap, repeat_disable;

varying vec4 tinta;

void vertex() {
	tinta = COLOR;
	float esc = length(MODEL_MATRIX[1].xyz);
	float baixo = UV.y * UV.y;                                  // a cauda balança, a cabeça não
	VERTEX.x += sin(INSTANCE_CUSTOM.y - UV.y * 4.0) * 0.07 * baixo;
	VERTEX.x *= INSTANCE_CUSTOM.x;                              // vira de lado aos poucos, como numa pirueta
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * esc, INV_VIEW_MATRIX[1] * esc, INV_VIEW_MATRIX[2] * esc, MODEL_MATRIX[3]);
}

void fragment() {
	vec4 f = texture(figura, UV);
	ALBEDO = mix(tinta.rgb * 0.75, vec3(0.95, 0.99, 1.0), smoothstep(0.55, 1.0, f.r));
	ALPHA = clamp(f.a * 2.2, 0.0, 0.95) * tinta.a;
}
