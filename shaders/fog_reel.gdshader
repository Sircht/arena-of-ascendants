// Fog de linha de visao com fade largo: fora da visao o mapa NAO fica preto.
// Ele ganha um veu claro, dessaturado e levemente azulado, e as formas continuam legiveis.
// COBERTURA TOTAL: a mascara e amostrada pela POSICAO NO MUNDO (nao pelo UV da
// malha) e o plano e gigante, entao alem da borda do mapa tambem ha fog, com
// fade ondulado e suave. Antes o manto so cobria as ilhas e a borda reta da
// malha revelava grade/cidade/faixa da zona abaixo (print do Christopher).
// O alfa de fog_tex diz a forca: 0 = visivel, alfa_explorado = ja visto, alfa_nunca = nunca visto.
// O vermelho guarda a força do passo anterior: `mistura` leva de um passo ao outro sem degrau.
// Onde mudar: data/visao.json, o jogo passa os numeros para os uniform abaixo.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

uniform sampler2D fog_tex : filter_linear;
uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform float mistura = 1.0;
uniform float alfa_max = 0.55;
uniform float escurecer = 0.38;
uniform float tirar_cor = 0.42;
uniform vec3 tinta = vec3(0.10, 0.12, 0.22);
uniform float tinta_forca = 0.18;
uniform float pontos_passo = 10.0;
uniform float pontos_raio = 1.35;
uniform float pontos_forca = 0.0;
uniform float suave = 1.4;
uniform float ondula = 0.0;
uniform float ondula_vel = 0.35;
uniform vec2 tamanho_mapa = vec2(120.0, 120.0);
uniform float alfa_fora = 1.0;
uniform float fade_fora_m = 3.5;
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 uv_mapa = (mundo + tamanho_mapa * 0.5) / tamanho_mapa;
	vec2 tx = 1.0 / vec2(textureSize(fog_tex, 0));
	vec2 uv = clamp(uv_mapa, vec2(0.001), vec2(0.999)) + ondula * tx * vec2(sin(uv_mapa.y * 37.0 + TIME * ondula_vel * 6.2832), cos(uv_mapa.x * 29.0 - TIME * ondula_vel * 5.1));
	float a = 0.0;
	float peso = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			float w = (2.0 - abs(float(i))) * (2.0 - abs(float(j)));
			vec4 passo = texture(fog_tex, uv + vec2(float(i), float(j)) * tx * suave);
			a += mix(passo.r, passo.a, mistura) * w;
			peso += w;
		}
	}
	a /= peso;
	float k = smoothstep(0.0, 1.0, clamp(a / max(alfa_max, 0.001), 0.0, 1.0));
	vec2 fora = abs(mundo) - tamanho_mapa * 0.5;
	float d_fora = max(fora.x, fora.y);
	float ondula_fora = sin(mundo.x * 0.33) * sin(mundo.y * 0.29) * 1.6 + sin((mundo.x + mundo.y) * 0.13) * 1.1;
	float k_fora = smoothstep(-0.5, fade_fora_m, d_fora + ondula_fora) * alfa_fora;
	k = max(k, k_fora);
	vec3 fundo = texture(tela, SCREEN_UV).rgb;
	float cinza = dot(fundo, vec3(0.299, 0.587, 0.114));
	vec3 cor = mix(fundo, vec3(cinza), tirar_cor * k);
	cor *= 1.0 - escurecer * k;
	cor = mix(cor, tinta, tinta_forca * k);
	vec2 grade = mod(vec2(FRAGCOORD.x + FRAGCOORD.y * 0.5, FRAGCOORD.y), vec2(pontos_passo)) - pontos_passo * 0.5;
	float ponto = smoothstep(pontos_raio, pontos_raio * 0.4, length(grade));
	cor *= 1.0 - pontos_forca * k * ponto;
	ALBEDO = cor;
	ALPHA = clamp(k * 1.15, 0.0, 1.0) * COLOR.a;
}
