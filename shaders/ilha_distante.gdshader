shader_type spatial;
// As outras Ilhas dos Ascendentes, ao longe (arena3d/mapa_runas.gd). Luz e sombra vêm prontas na cor do vértice
// (ferramentas/blender/ilhas_ascendentes.py) e o alfa diz o que brilha. Quanto mais funda, mais azul do céu.
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 ceu : source_color = vec3(0.36, 0.48, 0.62);
uniform float claridade = 1.35;
uniform float giro = 0.0;                  // só os aros dourados giram (voltas por minuto)
varying float veu;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	if (giro > 0.0) {
		float a = TIME * giro * 0.1047;
		VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz;
	}
	VERTEX.y += 0.35 * sin(TIME * 0.4 + centro.x);
	float y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	veu = clamp((-2.0 - y) / 36.0, 0.0, 0.85);
}

void fragment() {
	vec3 cor = COLOR.rgb * claridade;
	cor += COLOR.rgb * COLOR.a * (0.35 + 0.15 * sin(TIME * 1.3));
	ALBEDO = mix(cor, ceu, veu);
}
