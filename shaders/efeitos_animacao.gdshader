shader_type spatial;
// Efeitos das animacoes novas do Daiken, mortal no Shift e giro
// abaixado no E. A forma vem das texturas de mascara dele em
// assets/aura/, trocaveis por arquivo. Este shader so anima
// rolagem, erosao, janela e os valores da mascara.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mascara : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_borda : source_color = vec3(0.0, 0.35, 0.95);
uniform vec3 cor_meio : source_color = vec3(0.05, 0.8, 1.0);
uniform vec3 cor_nucleo : source_color = vec3(1.0, 0.72, 0.08);
uniform float intensidade : hint_range(0.0, 4.0) = 1.3;
uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform float alfa_base : hint_range(0.0, 1.0) = 0.95;
uniform vec2 repete_uv = vec2(1.0, 1.0);
uniform vec2 rolagem_uv = vec2(0.0, 0.0);
uniform float erosao : hint_range(0.0, 1.0) = 0.65;
uniform float janela_raio_min : hint_range(0.0, 1.0) = 0.0;
uniform float janela_raio_max : hint_range(0.0, 1.0) = 1.0;
uniform float fade_vertical : hint_range(0.0, 1.0) = 0.0;
uniform float usa_cor_vertice : hint_range(0.0, 1.0) = 0.0;
uniform float borda_vista : hint_range(0.0, 1.0) = 0.0;

// Correcao de leitura afiada pedida pelo Christopher: a forma vem da
// textura alterando valores e distorcendo. Limiar duro na mascara
// desenha a borda, rampa em degraus separa faixa escura, cor do
// heroi e nucleo claro fino, alfa opaco no corpo do efeito e
// erosao com corte seco. Sem blend aditivo lavando e sem EMISSION
// somando por cima do ALBEDO, que estourava o nucleo em branco
// macio no glow do Compatibility.
uniform float limiar_mascara : hint_range(0.0, 0.9) = 0.30;
uniform float dureza_borda : hint_range(0.005, 0.3) = 0.045;
uniform float opacidade : hint_range(0.0, 1.0) = 0.97;
uniform vec3 cor_escura : source_color = vec3(0.008, 0.03, 0.13);

float forma_dura(float m) {
    return smoothstep(limiar_mascara, limiar_mascara + dureza_borda, m);
}
vec3 rampa_degraus(float m, vec3 borda, vec3 meio, vec3 nucleo) {
    vec3 cor = cor_escura;
    cor = mix(cor, borda, smoothstep(limiar_mascara + 0.04, limiar_mascara + 0.08, m));
    cor = mix(cor, meio, smoothstep(0.58, 0.62, m));
    cor = mix(cor, vec3(0.92, 0.99, 1.0), smoothstep(0.90, 0.93, m));
    cor = mix(cor, nucleo, smoothstep(0.96, 0.99, m) * 0.75);
    return cor;
}

void fragment() {
    vec2 uv = UV * repete_uv + rolagem_uv * TIME;
    float m = texture(mascara, uv).r;
    float n = texture(ruido, UV * 3.0 + vec2(TIME * 0.05, -TIME * 0.11)).r;
    // Erosao com corte seco no fim da vida, sem fade generico.
    float dissipa = smoothstep(0.5, 0.8, progresso);
    m = clamp(m - erosao * dissipa * step(0.42, n), 0.0, 1.0);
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
    float borda = 1.0;
    if (borda_vista > 0.001) {
        float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
        borda = mix(0.03, 1.0, fresnel) * borda_vista + (1.0 - borda_vista);
    }
    vec3 cor = rampa_degraus(m, cor_borda, cor_meio, cor_nucleo);
    float vida = 1.0 - smoothstep(0.85, 1.0, progresso);
    float alfa = forma_dura(m) * alfa_base * opacidade * janela * vida * borda;
    if (usa_cor_vertice > 0.5) {
        alfa *= COLOR.a;
        cor = mix(cor, cor_nucleo, step(0.75, COLOR.r) * 0.45);
    }
    ALBEDO = cor * intensidade;
    ALPHA = alfa;
    if (ALPHA < 0.01) { discard; }
}
