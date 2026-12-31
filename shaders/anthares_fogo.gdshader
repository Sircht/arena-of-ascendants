shader_type spatial;
// Parede de fogo do Anthares: o anel do duelo e a onda do Q. Línguas de corte seco em três tons, subindo.
// UV.x corre pela parede, UV.y vai de 0 no alto a 1 no chão.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 borda : source_color = vec3(0.62, 0.05, 0.03);
uniform vec3 meio : source_color = vec3(1.0, 0.30, 0.10);
uniform vec3 nucleo : source_color = vec3(1.0, 0.86, 0.52);
uniform float forca : hint_range(0.0, 1.0) = 1.0;
uniform float voltas = 24.0;     // línguas de fogo em toda a parede
uniform float pressa = 2.2;
uniform float pontas = 0.0;      // 1 = as duas pontas da parede somem (onda aberta)

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	i.x = mod(i.x, voltas);
	float x1 = mod(i.x + 1.0, voltas);   // emenda sem risco onde a volta fecha
	return mix(mix(sorte(i), sorte(vec2(x1, i.y)), f.x), mix(sorte(i + vec2(0.0, 1.0)), sorte(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	float alto = 1.0 - UV.y;
	vec2 p = vec2(UV.x * voltas, UV.y * 1.5 + TIME * pressa);
	float n = ruido(p) * 0.58 + ruido(vec2(p.x * 2.0, p.y * 2.1 + 7.0)) * 0.42;
	float lado = mix(1.0, smoothstep(0.0, 0.28, UV.x) * (1.0 - smoothstep(0.72, 1.0, UV.x)), pontas);
	float corpo = n * 1.25 + 0.22 * lado - alto * 1.12;   // quanto mais alto, só as línguas mais fortes chegam
	// A crista do Q se divide em três pontas. O anel do duelo mantém seu perfil.
	float crista = pow(max(0.0, cos((UV.x - 0.5) * 24.0)), 3.0);
	float falha = ruido(vec2(p.x - alto * 1.4, p.y * 2.8));
	corpo += pontas * (0.26 * crista + 0.12 - 0.94 * smoothstep(0.58, 0.79, falha) * smoothstep(0.14, 0.48, alto));
	float forma = smoothstep(0.10, 0.15, corpo);
	vec3 c = mix(borda, meio, smoothstep(0.22, 0.28, corpo));
	c = mix(c, nucleo, smoothstep(0.62, 0.70, corpo));
	float fio = 1.0 - smoothstep(0.02, 0.075, abs(alto - 0.11 - 0.045 * n));
	ALBEDO = mix(c, nucleo, fio * pontas);
	ALPHA = forma * forca * lado;
}
