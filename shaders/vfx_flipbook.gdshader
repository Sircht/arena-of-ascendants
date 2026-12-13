// VFX DAS SKILLS: flipbook (sheet em grade) para partículas e quads.
// Usado por prototipos/vfx_skills/preview_vfx.gd (draw pass das GPUParticles3D) e por quem for ligar os VFX no jogo.
// - Sem luz (unshaded), sem escrita de profundidade, dos dois lados, filtro nearest (pixel art).
// - Textura com alpha RETO (não premultiplicado). A mistura é feita em premultiplicado aqui dentro,
//   o que deixa trocar ADITIVO <-> NORMAL (blend_mix) por uniform, sem segunda variante:
//     aditivo = 1.0 -> soma de luz (brilho, faísca)      aditivo = 0.0 -> mistura normal (fumaça, escuro)
// - Quadro do flipbook: vem de INSTANCE_CUSTOM.z (fase 0..1 da animação, preenchida pelo
//   ParticleProcessMaterial com anim_speed/anim_offset). Fora de partículas use quadro_fixo >= 0.
// - billboard = true: o quad vira de frente para a câmera (gira pelo ângulo da partícula, INSTANCE_CUSTOM.x).
//   billboard = false: usa a malha como está (ex.: vfx_anel / vfx_quad_chao deitados no chão).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform int colunas = 4;
uniform int linhas = 2;
uniform int quadro_inicio = 0;      // primeiro quadro usado (ex.: início do "quadros_loop")
uniform int quadros_usados = 8;     // quantos quadros a fase 0..1 percorre
uniform bool repetir = false;       // true: fase > 1 volta ao início (loop); false: para no último
uniform int quadro_fixo = -1;       // >= 0: ignora a partícula e mostra este quadro
uniform float aditivo : hint_range(0.0, 1.0) = 1.0;
uniform float intensidade = 1.0;    // multiplica a cor (brilho) sem mexer no alpha
uniform bool billboard = true;
uniform bool mascara_luminancia = false; // true: textura em tons de cinza (ex.: texturas/mascara_brilho_128.png) vira alpha; a cor vem da partícula

varying float v_quadro;

void vertex() {
	if (billboard) {
		mat4 mundo = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
		float a = INSTANCE_CUSTOM.x;
		mundo = mundo * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_MATRIX = VIEW_MATRIX * mundo;
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
	float total = float(max(quadros_usados, 1));
	float q = floor(INSTANCE_CUSTOM.z * total);
	q = repetir ? mod(q, total) : clamp(q, 0.0, total - 1.0);
	v_quadro = quadro_fixo >= 0 ? float(quadro_fixo) : float(quadro_inicio) + q;
}

void fragment() {
	float q = floor(v_quadro + 0.5);
	vec2 grade = vec2(float(colunas), float(linhas));
	vec2 celula = vec2(mod(q, grade.x), floor(q / grade.x));
	vec4 tex = texture(sheet, (celula + clamp(UV, vec2(0.0), vec2(0.9999))) / grade);
	if (mascara_luminancia) {
		tex = vec4(1.0, 1.0, 1.0, tex.r);
	}
	vec4 c = tex * COLOR;                       // COLOR = rampa de cor da partícula (cores do herói)
	float a = clamp(c.a, 0.0, 1.0);
	ALBEDO = c.rgb * a * intensidade;           // premultiplica aqui (o PNG é alpha reto)
	ALPHA = a * (1.0 - aditivo);                // 0 = soma pura; a = mistura normal
}
