shader_type spatial;
// Marca de chao da aura de ult. A forma vem da textura de mascara dele,
// em assets/aura/marca_chao_<heroi>.png, trocavel por arquivo. Este
// shader so anima rotacao, pulso, erosao e os valores da mascara.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mascara : filter_linear_mipmap;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_borda : source_color = vec3(0.55, 0.03, 0.0);
uniform vec3 cor_meio : source_color = vec3(1.0, 0.32, 0.0);
uniform vec3 cor_nucleo : source_color = vec3(1.0, 0.78, 0.16);
uniform float intensidade : hint_range(0.0, 3.0) = 1.25;
uniform float velocidade_rotacao : hint_range(-2.0, 2.0) = 0.25;
uniform float erosao : hint_range(0.0, 1.0) = 0.35;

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
    vec2 centro = UV - vec2(0.5);
    float raio = length(centro) * 2.0;
    float angulo = TIME * velocidade_rotacao;
    float c = cos(angulo);
    float s = sin(angulo);
    vec2 girado = mat2(vec2(c, -s), vec2(s, c)) * centro;
    float pulso = 1.0 + sin(TIME * 3.2) * 0.03;
    vec2 uv = girado / pulso + vec2(0.5);
    float m = texture(mascara, uv).r;
    float n = texture(ruido, uv * 2.0 + vec2(TIME * 0.03, -TIME * 0.02)).r;
    // Erosao com corte seco nas pontas fracas, sem fade generico.
    m = clamp(m - erosao * 0.35 * step(0.55, n) * (1.0 - m), 0.0, 1.0);
    float janela = smoothstep(0.16, 0.22, raio) * (1.0 - smoothstep(0.94, 1.0, raio));
    ALBEDO = rampa_degraus(m, cor_borda, cor_meio, cor_nucleo) * intensidade;
    ALPHA = smoothstep(limiar_mascara + 0.14, limiar_mascara + 0.14 + dureza_borda, m) * janela * opacidade;
    if (ALPHA < 0.01) { discard; }
}
