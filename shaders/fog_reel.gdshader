// Fog de linha de visão no estilo do reel do BAPBAP: fora da visão o chão NÃO fica preto.
// Ele escurece, perde cor e ganha uma trama de pontos fixa na tela; as formas continuam legíveis.
// Usado por arena3d/jogo_base.gd num plano logo acima do chão. O alfa de fog_tex diz a força:
// 0 = visível, ALFA_EXPLORADO (0,4) = já visto, ALFA_NUNCA (0,72) = nunca visto.
// Onde mudar: os uniform abaixo (o jogo não mexe neles).
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D fog_tex : filter_linear;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float alfa_max = 0.72;                    // alfa de "nunca visto" (força total)
uniform float escurecer = 0.62;                   // força total: tira 62% do brilho (já visto: ~35%)
uniform float tirar_cor = 0.85;                   // força total: tira 85% da saturação (já visto: ~50%)
uniform vec3 tinta = vec3(0.07, 0.08, 0.2);       // leve tom azul-noite
uniform float pontos_passo = 8.0;                 // distância entre os pontos da trama (px de tela)
uniform float pontos_raio = 1.9;                  // raio de cada ponto (px)
uniform float pontos_forca = 0.35;                // quanto cada ponto escurece

void fragment() {
	float k = clamp(texture(fog_tex, UV).a / alfa_max, 0.0, 1.0);
	vec3 cor = texture(tela, SCREEN_UV).rgb;
	float cinza = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(cor, vec3(cinza), tirar_cor * k);
	cor *= 1.0 - escurecer * k;
	cor = mix(cor, tinta, 0.18 * k);
	// trama de pontos em grade diagonal, presa à tela (não "nada" com a câmera em zoom)
	vec2 p = FRAGCOORD.xy / pontos_passo;
	p.x += floor(p.y) * 0.5;
	float d = length(fract(p) - 0.5) * pontos_passo;
	float ponto = 1.0 - smoothstep(pontos_raio - 0.6, pontos_raio + 0.6, d);
	cor *= 1.0 - pontos_forca * ponto * smoothstep(0.15, 0.6, k);
	ALBEDO = cor;
	ALPHA = smoothstep(0.0, 0.08, k);
}
