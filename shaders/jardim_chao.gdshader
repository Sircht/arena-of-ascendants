// CHÃO DO JARDIM DO MORI (assets/mori/efeitos/jardim.gd): luz de vela que se abre no chão, com a borda marcada
// na cor de quem lançou (âmbar para o seu time, vermelho para o inimigo). Plano de 2,2 x 2,2, raio da zona = 1.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 borda : source_color = vec3(1.0, 0.8, 0.48);
uniform float tempo = 0.0;
uniform float abre = 1.0;
uniform float forca = 1.0;
uniform float circo = 0.0;      // 1 = skin Grand Circus: raios de lona e beira em bandeirinhas

void fragment() {
	vec2 p = (UV - 0.5) * 2.2;
	float r = length(p);
	float n = texture(ruido, p * 0.45 + tempo * vec2(0.012, -0.02)).r;
	float n2 = texture(ruido, p * 1.3 - tempo * vec2(0.02, 0.01)).r;
	float raio = abre;
	float dentro = 1.0 - smoothstep(raio - 0.02, raio, r);
	// a beira: luz roída que escorre para dentro entre os lírios, sem fio em volta
	float n3 = texture(ruido, p * 2.6 + tempo * vec2(0.03, 0.04)).r;
	float falta = raio - r - (n3 - 0.35) * 0.16;           // quanto falta para a beira, com dentes
	float linha = smoothstep(0.0, 0.012, falta) * (1.0 - smoothstep(0.02, 0.10, falta)) * dentro;
	float veu = smoothstep(raio - 0.34, raio - 0.03, r + (n - 0.5) * 0.10) * dentro;
	float luz = pow(max(0.0, 1.0 - r / max(raio, 0.01)), 1.4) * dentro;
	float manchas = smoothstep(0.52, 0.74, n2) * dentro * 0.5;
	vec3 morno = vec3(1.0, 0.86, 0.62);
	ALBEDO = mix(mix(morno, borda, veu * 0.8), mix(borda, vec3(1.0), 0.35), linha);
	ALPHA = clamp(linha * 0.62 + veu * 0.34 + luz * 0.20 + manchas * 0.10, 0.0, 0.9) * forca;
	if (circo > 0.5) {
		float g = atan(p.y, p.x) / 6.28318;
		float ponta = abs(fract(g * 28.0) - 0.5) * 2.0;
		float falta2 = raio - r;                                 // bandeirinhas apontam para dentro, na cor de quem lançou
		float band = smoothstep(0.0, 0.012, falta2) * (1.0 - smoothstep(0.0, 0.014, falta2 - 0.15 * ponta));
		float raios = smoothstep(-0.15, 0.15, sin(g * 6.28318 * 14.0));
		float pano = dentro * smoothstep(0.30, 0.95, r / max(raio, 0.01));
		float estrela = 0.20 + 0.24 * pow(abs(fract(g * 8.0) - 0.5) * 2.0, 1.6);
		float astro = (1.0 - smoothstep(estrela - 0.012, estrela, r / max(raio, 0.01))) * dentro;
		vec3 creme = vec3(1.0, 0.93, 0.80);
		vec3 tira = mix(borda, creme, step(0.5, fract(g * 14.0)));
		ALBEDO = mix(mix(mix(vec3(0.80, 0.10, 0.12), creme, raios), vec3(1.0, 0.76, 0.30), astro), tira, band);
		ALPHA = clamp(max(pano * 0.34, astro * 0.42) + band * 0.62, 0.0, 0.9) * forca;
	}
}
