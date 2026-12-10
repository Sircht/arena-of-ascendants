// FILTRO DE PIXEL do cenário (céu, ilha e chão). Os heróis, efeitos e a interface são desenhados
// depois e não passam por aqui: ficam nítidos.
// Lê o que já está na tela, junta em blocos de "tam" pixels (pixel grande), e desenha um contorno
// escuro onde a cor muda de repente (borda de pedra, beirada da ilha). Opcional: reduz as cores.
// Os números vêm de mundo/filtro_pixel.gd (painel F6).
shader_type canvas_item;

uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform float tam = 3.0;                 // tamanho do pixel grande, em pixels da tela
uniform vec2 origem = vec2(0.0);         // onde o canto (0,0) do mundo está na tela: a grade anda junto (sem tremido)
uniform bool contorno = true;
uniform vec4 cor_contorno : source_color = vec4(0.055, 0.043, 0.075, 1.0);
uniform float forca_contorno : hint_range(0.0, 1.0) = 0.55;
uniform float sens_contorno : hint_range(0.02, 1.0) = 0.22;   // quanto a cor precisa mudar para virar linha
uniform float cores : hint_range(0.0, 32.0) = 0.0;            // 0 = cores normais; 4..16 = paleta reduzida

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec3 bloco(vec2 px, vec2 sps) {
	// centro do bloco que contém o pixel px (pixels da tela)
	vec2 b = floor((px - origem) / tam) * tam + origem + tam * 0.5;
	return textureLod(tela, b * sps, 0.0).rgb;
}

void fragment() {
	vec2 sps = SCREEN_PIXEL_SIZE;
	vec2 px = SCREEN_UV / sps;
	vec3 c = bloco(px, sps);
	if (contorno) {
		float l = lum(c);
		// vizinho mais claro: este bloco está do lado escuro da borda -> vira linha
		float m = 0.0;
		m = max(m, lum(bloco(px + vec2(tam, 0.0), sps)) - l);
		m = max(m, lum(bloco(px - vec2(tam, 0.0), sps)) - l);
		m = max(m, lum(bloco(px + vec2(0.0, tam), sps)) - l);
		m = max(m, lum(bloco(px - vec2(0.0, tam), sps)) - l);
		float k = smoothstep(sens_contorno, sens_contorno * 1.6, m);
		c = mix(c, cor_contorno.rgb, k * forca_contorno);
	}
	if (cores >= 2.0) {
		c = floor(c * cores + 0.5) / cores;
	}
	COLOR = vec4(c, 1.0);
}
