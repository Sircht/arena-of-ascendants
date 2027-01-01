shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

// Overlay fantasma sobre modelo normal 100% opaco: sem transparencia do corpo.
// So contorno luminoso azul palido marcado pelo fresnel, veu bem leve e
// fumaca suave subindo. Usar como material_overlay, nunca material_override.
// Parametros vem de data/invisibilidade_fantasma_overlay.json.
uniform vec4 cor_fantasma : source_color = vec4(0.62, 0.82, 1.0, 1.0);
uniform vec4 cor_contorno : source_color = vec4(0.85, 0.96, 1.0, 1.0);
uniform float alfa_veu : hint_range(0.0, 1.0) = 0.04;
uniform float alfa_contorno : hint_range(0.0, 1.0) = 0.95;
uniform float forca_fresnel : hint_range(0.5, 6.0) = 1.9;
uniform float velocidade_fumaca : hint_range(0.0, 2.0) = 0.35;
uniform float forca_fumaca : hint_range(0.0, 1.0) = 0.45;
uniform float brilho : hint_range(0.0, 3.0) = 1.05;
uniform float expansao_contorno : hint_range(0.0, 0.05) = 0.012;

varying vec3 pos_local;

void vertex() {
	pos_local = VERTEX;
	VERTEX += NORMAL * expansao_contorno;
}

float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido_suave(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ruido(i), ruido(i + vec2(1.0, 0.0)), f.x),
		mix(ruido(i + vec2(0.0, 1.0)), ruido(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), forca_fresnel);
	vec2 uv_f = vec2(pos_local.x * 3.0 + pos_local.z * 2.0,
		pos_local.y * 1.6 - TIME * velocidade_fumaca);
	float fumaca = ruido_suave(uv_f * 2.2) * ruido_suave(uv_f * 4.7 + 13.1);
	float dissolve_topo = smoothstep(2.15, 1.55, pos_local.y);
	float veu = fumaca * forca_fumaca * dissolve_topo;
	vec3 cor = mix(cor_fantasma.rgb, cor_contorno.rgb, fres);
	ALBEDO = cor;
	EMISSION = cor * brilho * (fres * 0.9 + veu * 0.35);
	ALPHA = clamp(alfa_veu + fres * alfa_contorno + veu * 0.35, 0.0, 0.96);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
