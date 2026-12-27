shader_type spatial;
// Área do dreno do Voraz no chão: um cone (Q) ou o círculo inteiro (ult), com ondas correndo para o centro.
// O plano tem o dono no meio e a frente em +X.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(0.86, 0.16, 0.3);
uniform float meio_arco = 0.52;                          // radianos; PI = círculo inteiro
uniform float forca : hint_range(0.0, 1.0) = 0.0;        // aparece e some
uniform float cheio : hint_range(0.0, 1.0) = 0.0;        // cresce com o tempo de dreno

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float ang = abs(atan(p.y, p.x));
	float dentro = step(d, 1.0) * smoothstep(0.03, -0.03, ang - meio_arco);
	float ondas = pow(sin(d * 16.0 + TIME * (7.0 + 5.0 * cheio)) * 0.5 + 0.5, 4.0) * smoothstep(1.0, 0.3, d);
	float raios = pow(sin(atan(p.y, p.x) * 22.0 + sin(d * 9.0 + TIME * 3.0)) * 0.5 + 0.5, 6.0);
	float beira = smoothstep(0.955, 0.98, d) + smoothstep(0.05, 0.0, abs(ang - meio_arco) * d) * step(meio_arco, 3.0);
	ALBEDO = mix(cor, vec3(1.0, 0.75, 0.78), ondas * 0.35);
	ALPHA = forca * dentro * clamp(0.10 + 0.10 * cheio + ondas * 0.30 + raios * ondas * 0.25 + clamp(beira, 0.0, 1.0) * 0.65, 0.0, 0.85);
}
