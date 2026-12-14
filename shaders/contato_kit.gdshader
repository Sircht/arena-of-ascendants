// AMBIÊNCIA DA ARENA: sombra de contato falsa sob cada peça do kit (assenta paredes e caixas no chão).
// Quadrado escuro com borda macia de 'margem' metros; tamanho real vem em INSTANCE_CUSTOM.xy.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform float forca = 0.45;
uniform float margem = 0.6;

varying vec2 tam;

void vertex() {
	tam = INSTANCE_CUSTOM.xy;
}

void fragment() {
	// distância (em metros) até a borda do quadrado, por eixo
	vec2 m = (0.5 - abs(UV - 0.5)) * tam;
	float a = smoothstep(0.0, margem, m.x) * smoothstep(0.0, margem, m.y);
	ALBEDO = vec3(0.08, 0.06, 0.1);
	ALPHA = a * forca;
}
