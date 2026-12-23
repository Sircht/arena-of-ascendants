shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Chão da ult do Boreas: gelo que se espalha do centro, rachaduras e vento girando em espiral.
// Quem manda nos valores é assets/mag/efeitos/zero_absoluto.gd.
uniform sampler2D rachadura : repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float abre = 1.0;      // 0 = nada, 1 = gelo até a borda da zona
uniform float vento = 1.0;     // força da neve girando
uniform float brilho = 0.0;    // clarão ao ativar e no fim
uniform float opacidade = 1.0;
uniform float tempo = 0.0;
uniform vec3 fundo : source_color = vec3(0.16, 0.47, 0.86);
uniform vec3 gelo : source_color = vec3(0.50, 0.82, 1.0);
uniform vec3 neve : source_color = vec3(0.95, 0.99, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU;
	float irregular = texture(ruido, p * 0.8).r - 0.5;
	float borda = abre * (1.0 + 0.10 * irregular);
	float dentro = 1.0 - smoothstep(borda - 0.03, borda, r);
	if (dentro < 0.004) { discard; }
	// rachaduras do gelo: linhas claras do Voronoi
	float veio = smoothstep(0.62, 0.9, texture(rachadura, p * 1.3).r);
	// vento: riscos que giram e entram para o centro (voltas inteiras, para não ter emenda)
	vec2 esp = vec2(ang * 3.0 + log(r + 0.12) * 0.9 - tempo * 0.55, r * 1.1 + tempo * 0.12);
	float n = textureGrad(ruido, esp, dFdx(p) * 0.6, dFdy(p) * 0.6).r;
	float risco = smoothstep(0.52, 0.72, n) * smoothstep(0.05, 0.35, r);
	float geada = smoothstep(borda - 0.26, borda - 0.02, r);
	vec3 cor = mix(fundo, gelo, clamp(0.35 + irregular + geada * 0.5, 0.0, 1.0));
	cor = mix(cor, neve, clamp(veio * 0.45 + risco * vento * 0.8 + geada * 0.45 + brilho, 0.0, 1.0));
	float a = 0.42 + veio * 0.12 + risco * vento * 0.34 + geada * 0.34 + brilho * 0.4;
	ALBEDO = cor;
	ALPHA = clamp(a, 0.0, 0.94) * dentro * opacidade;
}
