shader_type spatial;
// Círculo da Ascensão Seráfica no chão: dois anéis com marcas de sol girando e raios de luz correndo para o centro.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.74, 0.24);
uniform vec3 nucleo : source_color = vec3(1.0, 0.95, 0.74);
uniform float forca : hint_range(0.0, 1.0) = 0.0;        // aparece e some

float anel(float d, float r, float meia) {
	return smoothstep(meia, meia * 0.4, abs(d - r));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float a = atan(p.y, p.x);
	float ondas = pow(sin(d * 13.0 + TIME * 7.0) * 0.5 + 0.5, 5.0) * smoothstep(1.0, 0.3, d);
	float raios = pow(abs(cos((a + TIME * 0.12) * 8.0)), 26.0) * smoothstep(0.2, 0.5, d) * step(d, 0.8);
	float runas = step(0.5, fract((a - TIME * 0.2) * 5.7296)) * step(abs(d - 0.885), 0.028);
	float aneis = anel(d, 0.975, 0.02) + anel(d, 0.80, 0.012);
	float luz = clamp(aneis + runas * 0.55, 0.0, 1.0);
	ALBEDO = mix(cor, nucleo, clamp(luz * 0.6 + ondas * 0.5, 0.0, 1.0));
	ALPHA = forca * step(d, 1.0) * clamp(0.09 + ondas * 0.22 + raios * 0.28 + luz * 0.7, 0.0, 0.85);
}
