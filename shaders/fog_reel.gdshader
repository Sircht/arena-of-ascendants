// Fog de linha de visão com fade largo: fora da visão o mapa NÃO fica preto.
// Ele ganha um véu claro, dessaturado e levemente azulado, e as formas continuam legíveis.
// Usado por arena3d/jogo_base.gd num plano logo acima do chão, sem teste de profundidade
// para o véu cobrir também a parte alta de casa, pedra, árvore e personagem.
// O alfa de fog_tex diz a força: 0 = visível, alfa_explorado = já visto, alfa_nunca = nunca visto.
// Onde mudar: data/visao.json, o jogo passa os números para os uniform abaixo.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

uniform sampler2D fog_tex : filter_linear;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float alfa_max = 0.55;                    // alfa de "nunca visto" (força total)
uniform float escurecer = 0.38;                   // força total: tira 38% do brilho (já visto: ~25%)
uniform float tirar_cor = 0.42;                   // força total: tira 42% da saturação (já visto: ~27%)
uniform vec3 tinta = vec3(0.10, 0.12, 0.22);       // tom azulado claro do véu
uniform float tinta_forca = 0.18;                 // quanto a tinta mistura na força total
uniform float pontos_passo = 10.0;                 // distância entre os pontos da trama (px de tela)
uniform float pontos_raio = 1.35;                  // raio de cada ponto (px)
uniform float pontos_forca = 0.0;                // quanto cada ponto escurece (0 = sem trama; era 0,2: "pontilhado")
uniform float suave = 1.4;                        // raio do desfoque da máscara, em células (1 célula = 0,75 m)
uniform float ondula = 0.0;                       // borda viva: quanto a borda ondula (células)
uniform float ondula_vel = 0.35;                  // velocidade da ondulação

void fragment() {
	// máscara de células (0,75 m) suavizada em raio largo: o corte da parede e a borda do raio
	// viram degradê macio, sem degraus de célula nem anel duro. Custo: 9 leituras por pixel.
	vec2 tx = 1.0 / vec2(textureSize(fog_tex, 0));
	vec2 uv = UV + ondula * tx * vec2(sin(UV.y * 37.0 + TIME * ondula_vel * 6.2832),
		cos(UV.x * 29.0 - TIME * ondula_vel * 5.1));
	float a = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			float w = (2.0 - abs(float(x))) * (2.0 - abs(float(y)));
			a += texture(fog_tex, uv + vec2(float(x), float(y)) * tx * suave).a * w;
		}
	}
	a /= 16.0;
	float k = smoothstep(0.0, 1.0, clamp(a / alfa_max, 0.0, 1.0));
	vec3 cor = texture(tela, SCREEN_UV).rgb;
	float cinza = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(cor, vec3(cinza), tirar_cor * k);
	cor *= 1.0 - escurecer * k;
	cor = mix(cor, tinta, tinta_forca * k);
	// trama de pontos em grade diagonal, presa à tela (não "nada" com a câmera em zoom)
	vec2 p = FRAGCOORD.xy / pontos_passo;
	p.x += floor(p.y) * 0.5;
	float d = length(fract(p) - 0.5) * pontos_passo;
	float ponto = 1.0 - smoothstep(pontos_raio - 0.6, pontos_raio + 0.6, d);
	cor *= 1.0 - pontos_forca * ponto * smoothstep(0.15, 0.6, k);
	ALBEDO = cor;
	ALPHA = clamp(k * 1.15, 0.0, 1.0) * COLOR.a;   // acompanha o degradê da máscara, sem degrau na borda
}
