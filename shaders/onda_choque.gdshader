shader_type spatial;
// Brilho da palma do Daiken antes do cone. A forma vem da textura
// de mascara dele em assets/aura/brilho_palma_daiken.png. Este
// shader so anima expansao, erosao e os valores da mascara.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D mascara : filter_linear_mipmap;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_borda : source_color = vec3(0.0, 0.35, 0.95);
uniform vec3 cor_meio : source_color = vec3(0.05, 0.8, 1.0);
uniform vec3 cor_nucleo : source_color = vec3(1.0, 0.72, 0.08);
uniform float intensidade : hint_range(0.0, 4.0) = 1.35;
uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform float erosao : hint_range(0.0, 1.0) = 0.55;
uniform bool billboard = false;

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

void vertex() {
    if (billboard) {
        vec3 escala = vec3(
            length(MODEL_MATRIX[0].xyz),
            length(MODEL_MATRIX[1].xyz),
            length(MODEL_MATRIX[2].xyz));
        MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
            INV_VIEW_MATRIX[0] * escala.x,
            INV_VIEW_MATRIX[1] * escala.y,
            INV_VIEW_MATRIX[2] * escala.z,
            MODEL_MATRIX[3]);
    }
}

void fragment() {
    float m = texture(mascara, UV).r;
    float n = texture(ruido, UV * 2.5 + vec2(TIME * 0.15, -TIME * 0.1)).r;
    m = clamp(m - erosao * progresso * step(0.5, n), 0.0, 1.0);
    float vida = 1.0 - smoothstep(0.8, 1.0, progresso);
    ALBEDO = rampa_degraus(m, cor_borda, cor_meio, cor_nucleo) * intensidade;
    ALPHA = forma_dura(m) * opacidade * vida;
    if (ALPHA < 0.01) { discard; }
}
