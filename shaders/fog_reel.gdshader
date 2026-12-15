// Fog de linha de visão no estilo do reel do BAPBAP: fora da visão o chão NÃO fica preto.
// Ele escurece, perde cor e ganha uma trama de pontos fixa na tela; as formas continuam legíveis.
// Usado por arena3d/jogo_base.gd num plano logo acima do chão. O alfa de fog_tex diz a força:
// 0 = visível, ALFA_EXPLORADO (0,62) = já visto, ALFA_NUNCA (0,88) = nunca visto.
// Onde mudar: os uniform abaixo (o jogo não mexe neles).
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D fog_tex : filter_linear;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float alfa_max = 0.88;                    // alfa de "nunca visto" (força total)
uniform float escurecer = 0.74;                   // força total: tira 62% do brilho (já visto: ~35%)
uniform float tirar_cor = 0.8;                   // força total: tira 85% da saturação (já visto: ~50%)
uniform vec3 tinta = vec3(0.03, 0.04, 0.10);       // leve tom azul-noite
uniform float pontos_passo = 10.0;                 // distância entre os pontos da trama (px de tela)
uniform float pontos_raio = 1.35;                  // raio de cada ponto (px)
uniform float pontos_forca = 0.0;                // quanto cada ponto escurece (0 = sem trama; era 0,2: "pontilhado")
uniform float suave = 0.5;                        // raio do desfoque da máscara, em células (1 célula = 0,75 m)
uniform float ondula = 0.0;                       // borda viva: quanto a borda ondula (células)
uniform float ondula_vel = 0.35;                  // velocidade da ondulação

void fragment() {
	// máscara de células (0,75 m) pouco suavizada: borda dura seguindo a parede: filtro tenda 3x3 sobre a textura já filtrada
	// em linear = borda redonda e macia, sem degraus de célula. Custo: 9 leituras por pixel.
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
	cor = mix(cor, tinta, 0.32 * k);
	// trama de pontos em grade diagonal, presa à tela (não "nada" com a câmera em zoom)
	vec2 p = FRAGCOORD.xy / pontos_passo;
	p.x += floor(p.y) * 0.5;
	float d = length(fract(p) - 0.5) * pontos_passo;
	float ponto = 1.0 - smoothstep(pontos_raio - 0.6, pontos_raio + 0.6, d);
	cor *= 1.0 - pontos_forca * ponto * smoothstep(0.15, 0.6, k);
	ALBEDO = cor;
	ALPHA = clamp(k * 1.15, 0.0, 1.0);   // acompanha o degradê da máscara, sem degrau na borda
}
