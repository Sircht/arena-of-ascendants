shader_type spatial;
// Coelho de fogo da skin Grand Circus da Ember (assets/vorana/efeitos/coelhos.gd): figura sempre de frente para a câmera.
// COLOR = cor do time e força. INSTANCE_CUSTOM: x = desenho (0 corre, 1 pula), y = lado para onde olha (-1 ou 1), z = tempo, w = quanto já queimou.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D figuras : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;

varying vec4 tinta;
varying vec4 dado;

void vertex() {
	tinta = COLOR;
	dado = INSTANCE_CUSTOM;
	float esc = length(MODEL_MATRIX[1].xyz);
	VERTEX.x *= dado.y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * esc, INV_VIEW_MATRIX[1] * esc, INV_VIEW_MATRIX[2] * esc, MODEL_MATRIX[3]);
}

void fragment() {
	float solto = dado.x < 0.5 ? smoothstep(0.75, 0.1, UV.x) : smoothstep(0.4, 1.0, UV.y);      // a cauda e a base são fogo solto; o corpo fica firme
	vec2 uv = UV + vec2(0.0, sin(UV.x * 16.0 + dado.z * 17.0) * 0.022 * solto);
	uv.x += sin(UV.y * 18.0 - dado.z * 14.0) * 0.012 * solto;
	uv = clamp(uv, vec2(0.006), vec2(0.994));
	vec4 f = texture(figuras, vec2((uv.x + step(0.5, dado.x)) * 0.5, uv.y));
	float n = texture(ruido, UV * 0.8 + vec2(0.0, dado.z * 0.35)).r;
	float queima = smoothstep(0.0, 0.10, n + 0.25 - dado.w * 1.35);
	ALBEDO = f.rgb * tinta.rgb * 1.12 + vec3(1.0, 0.75, 0.3) * (1.0 - smoothstep(0.0, 0.35, n + 0.25 - dado.w * 1.35)) * step(0.001, dado.w) * 0.6;
	ALPHA = f.a * queima * tinta.a;
}
