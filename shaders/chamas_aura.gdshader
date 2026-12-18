shader_type spatial;
// Chamas subindo em volta do corpo. A forma vem da textura de mascara
// dele, em assets/aura/chamas_<heroi>.png, num cilindro aberto baixo.
// Este shader so anima o panning subindo, a erosao e os valores.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mascara : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_borda : source_color = vec3(0.55, 0.03, 0.0);
uniform vec3 cor_meio : source_color = vec3(1.0, 0.32, 0.0);
uniform vec3 cor_nucleo : source_color = vec3(1.0, 0.78, 0.16);
uniform float intensidade : hint_range(0.0, 3.0) = 1.25;
uniform float alfa : hint_range(0.0, 1.0) = 0.85;
uniform float velocidade : hint_range(0.0, 3.0) = 0.55;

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
    vec2 uv = vec2(UV.x * 2.0, UV.y + TIME * velocidade * 0.25);
    float m = texture(mascara, uv).r;
    float n = texture(ruido, vec2(UV.x * 3.0, UV.y * 1.5 - TIME * velocidade * 0.18)).r;
    m = clamp(m - 0.30 * step(0.6, n) * (1.0 - m), 0.0, 1.0);
    // Lingua de chama afiada: o limiar sobe com a altura, a ponta
    // corta seca em vez de dissolver em fade, pernas visiveis.
    float limiar_altura = limiar_mascara + 0.14 + smoothstep(0.45, 1.0, UV.y) * 0.45;
    float forma = smoothstep(limiar_altura, limiar_altura + dureza_borda, m);
    float janela = smoothstep(0.0, 0.06, UV.y);
    ALBEDO = rampa_degraus(m, cor_borda, cor_meio, cor_nucleo) * intensidade;
    ALPHA = forma * janela * alfa * opacidade;
    if (ALPHA < 0.01) { discard; }
}
