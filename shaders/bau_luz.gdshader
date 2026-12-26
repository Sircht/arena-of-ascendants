// LUZ DA ARCA (arena3d/bau_3d.gd): um plano virado para a câmera, sem textura.
// modo 0: halo macio com feixes opcionais (raios); modo 1: fio de luz de pé, para achar a arca de longe.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform int modo = 0;
uniform vec4 cor : source_color = vec4(1.0);
uniform float forca = 0.3;
uniform float raios = 0.0;
uniform float giro = 0.0;

void vertex() {
	vec2 lado = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	if (modo == 1) {
		vec3 olho = INV_VIEW_MATRIX[0].xyz;
		vec3 p = MODEL_MATRIX[3].xyz + normalize(vec3(olho.x, 0.0, olho.z)) * VERTEX.x * lado.x + vec3(0.0, VERTEX.y * lado.y, 0.0);
		VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	} else {
		VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz + vec3(VERTEX.xy * lado, 0.0);
	}
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a;
	if (modo == 1) {
		float x = 1.0 - abs(p.x);
		a = x * x * x * UV.y * UV.y * smoothstep(1.0, 0.93, UV.y);
	} else {
		float r = length(p);
		float d = clamp(1.0 - r, 0.0, 1.0);
		a = d * d * (0.6 + 0.4 * d);
		if (raios > 0.0) {
			// feixes de larguras diferentes, girando em sentidos opostos; quase nada embaixo
			float an = atan(-p.y, p.x);
			float f = pow(0.5 + 0.5 * sin(an * 7.0 + giro), 5.0) + 0.7 * pow(0.5 + 0.5 * sin(an * 4.0 - giro * 0.7 + 1.3), 9.0);
			a += raios * f * d * smoothstep(0.08, 0.35, r) * smoothstep(-0.35, 0.35, -p.y);
		}
	}
	ALBEDO = cor.rgb;
	ALPHA = clamp(a * forca, 0.0, 1.0);
}
