// CHÃO DA ARCA (arena3d/bau_3d.gd): sombra de contato, luz derramada, anel no raio real de abrir e o arco
// que enche com quem está abrindo. Um plano só, sem textura. O plano mede 2,4 raios de lado.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform vec4 cor_anel : source_color = vec4(1.0, 0.83, 0.5, 1.0);
uniform float forca_anel = 0.5;
uniform vec4 cor_arco : source_color = vec4(1.0);
uniform float progresso = 0.0;
uniform vec4 cor_luz : source_color = vec4(1.0);
uniform float forca_luz = 0.0;
uniform float sombra = 0.45;

void fragment() {
	vec2 p = (UV - 0.5) * 2.4;      // 1.0 = raio de abrir
	float r = length(p);
	float fio = fwidth(r);
	float volta = fract(atan(p.x, -p.y) / TAU + 1.0);
	float anel = (1.0 - smoothstep(0.012, 0.012 + fio, abs(r - 0.97))) * forca_anel;
	float veu = smoothstep(0.55, 0.96, r) * (1.0 - step(0.97, r)) * forca_anel * 0.22;
	float arco = (1.0 - smoothstep(0.032, 0.032 + fio, abs(r - 1.05))) * step(volta, progresso) * step(0.001, progresso);
	float claro = max(anel, veu);
	vec3 cor = mix(cor_anel.rgb, cor_arco.rgb, arco);
	claro = max(claro, arco * 0.95);
	float poca = pow(clamp(1.0 - r / 1.15, 0.0, 1.0), 1.6) * forca_luz;
	cor = mix(cor, cor_luz.rgb, poca / max(poca + claro, 0.001));
	claro = clamp(claro + poca, 0.0, 1.0);
	float escuro = sombra * smoothstep(0.85, 0.30, r) * (1.0 - claro);
	float a = claro + escuro;
	ALBEDO = cor * claro / max(a, 0.001);
	ALPHA = a;
}
