shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
// Partícula 2D das camadas de efeito: de frente para a câmera, ou faísca esticada no rumo do voo.
uniform sampler2D mascara : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 grade = vec2(1.0);
uniform float faisca = 0.0;
uniform float cobre = 0.92;     // 0 = só luz, 1 = tinta cheia (fumaça)
varying float sorte;

void vertex() {
	float tam = length(MODEL_MATRIX[0].xyz);
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 lado = INV_VIEW_MATRIX[0].xyz;
	vec3 alto = INV_VIEW_MATRIX[1].xyz;
	vec2 v = VERTEX.xy;
	if (faisca > 0.5) {
		alto = normalize(MODEL_MATRIX[1].xyz);
		lado = normalize(cross(alto, INV_VIEW_MATRIX[2].xyz));
	} else {
		float g = INSTANCE_CUSTOM.x;
		v = mat2(vec2(cos(g), -sin(g)), vec2(sin(g), cos(g))) * v;
	}
	VERTEX = centro + (lado * v.x + alto * v.y) * tam;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	sorte = floor(fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453) * grade.x * grade.y);
}

void fragment() {
	vec2 uv = (vec2(mod(sorte, grade.x), floor(sorte / grade.x)) + UV) / grade;
	vec4 t = texture(mascara, uv);
	float a = smoothstep(0.04, 0.7, t.a * max(max(t.r, t.g), t.b)) * COLOR.a;
	if (a < 0.004) { discard; }
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * a;   // a cor da partícula chega em sRGB: sem isto fica desbotada
	ALPHA = a * cobre;
}
