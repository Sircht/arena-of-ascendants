shader_type spatial;
// Cone de onda do Daiken saindo da palma da mao, na direcao da mira.
// A forma vem das texturas de mascara dele em assets/aura/,
// trocaveis por arquivo. UV.x vai de uma borda do cone a outra,
// UV.y vai do apex na mao ate a ponta. Este shader so anima
// abertura, avanco, erosao na ponta e os valores da mascara.
// Quem dissipa e so a ponta, a aura cresce no disparo.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mascara : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_borda : source_color = vec3(0.0, 0.35, 0.95);
uniform vec3 cor_meio : source_color = vec3(0.05, 0.8, 1.0);
uniform vec3 cor_nucleo : source_color = vec3(1.0, 0.72, 0.08);
uniform float intensidade : hint_range(0.0, 4.0) = 1.35;
uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform float abertura : hint_range(0.0, 1.0) = 1.0;
uniform float alfa_base : hint_range(0.0, 1.0) = 0.95;
uniform float repete_u : hint_range(0.25, 8.0) = 1.0;
uniform float avanco : hint_range(-2.0, 2.0) = 0.6;
uniform float erosao : hint_range(0.0, 1.0) = 0.7;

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
    float lateral = abs(UV.x * 2.0 - 1.0);
    float janela_cone = 1.0 - smoothstep(abertura - 0.03, abertura, lateral);
    vec2 uv = vec2(UV.x * repete_u, UV.y - progresso * avanco);
    float m = texture(mascara, uv).r;
    float n = texture(ruido, UV * vec2(3.0, 2.0) + vec2(0.0, -TIME * 0.25)).r;
    // Erosao com corte seco so na ponta e no fim da vida da onda.
    float dissipa = smoothstep(0.55, 0.75, progresso) * smoothstep(0.35, 0.8, UV.y);
    m = clamp(m - erosao * dissipa * step(0.45, n), 0.0, 1.0);
    float janela_raio = smoothstep(0.0, 0.04, UV.y) * (1.0 - smoothstep(0.96, 1.0, UV.y) * 0.6);
    float vida = 1.0 - smoothstep(0.85, 1.0, progresso);
    ALBEDO = rampa_degraus(m, cor_borda, cor_meio, cor_nucleo) * intensidade;
    ALPHA = smoothstep(limiar_mascara + 0.06, limiar_mascara + 0.06 + dureza_borda, m) * alfa_base * opacidade * janela_cone * janela_raio * vida;
    if (ALPHA < 0.01) { discard; }
}
