shader_type spatial;
// Faixa escura de contraste dos efeitos do Daiken: azul marinho
// quase preto por baixo, pinceladas ciano afiadas por cima. A forma
// vem das texturas de mascara dele em assets/aura/. Este shader so
// anima rolagem, erosao e os valores da mascara, com limiar duro e
// alfa opaco para a faixa segurar o contraste de verdade.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mascara : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_escura_faixa : source_color = vec3(0.008, 0.025, 0.09);
uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform float alfa_base : hint_range(0.0, 1.0) = 0.97;
uniform vec2 repete_uv = vec2(1.0, 1.0);
uniform vec2 rolagem_uv = vec2(0.0, 0.0);
uniform float erosao : hint_range(0.0, 1.0) = 0.55;
uniform float janela_raio_min : hint_range(0.0, 1.0) = 0.0;
uniform float janela_raio_max : hint_range(0.0, 1.0) = 1.0;
uniform float fade_vertical : hint_range(0.0, 1.0) = 0.0;
uniform float limiar_mascara : hint_range(0.0, 0.9) = 0.20;
uniform float dureza_borda : hint_range(0.005, 0.3) = 0.045;
uniform float opacidade : hint_range(0.0, 1.0) = 0.98;

void fragment() {
    vec2 uv = UV * repete_uv + rolagem_uv * TIME;
    float m = texture(mascara, uv).r;
    float n = texture(ruido, UV * 3.0 + vec2(-TIME * 0.07, TIME * 0.05)).r;
    float dissipa = smoothstep(0.55, 0.85, progresso);
    m = clamp(m - erosao * dissipa * step(0.45, n), 0.0, 1.0);
    float janela = 1.0;
    if (janela_raio_min > 0.001 || janela_raio_max < 0.999) {
        float raio = length(UV - vec2(0.5)) * 2.0;
        janela = smoothstep(janela_raio_min, janela_raio_min + 0.05, raio)
            * (1.0 - smoothstep(janela_raio_max - 0.04, janela_raio_max, raio));
    }
    if (fade_vertical > 0.001) {
        janela *= smoothstep(0.0, fade_vertical * 0.35, UV.y)
            * (1.0 - smoothstep(1.0 - fade_vertical * 0.35, 1.0, UV.y));
    }
    float vida = 1.0 - smoothstep(0.85, 1.0, progresso);
    ALBEDO = cor_escura_faixa;
    ALPHA = smoothstep(limiar_mascara, limiar_mascara + dureza_borda, m)
        * alfa_base * opacidade * janela * vida;
    if (ALPHA < 0.01) { discard; }
}
