shader_type spatial;
// Labaredas da Marcha do Rei: cada cartão é uma chama de corte seco em três tons, virada para a câmera e presa
// no chão. INSTANCE_CUSTOM: x = sorteio dela, y = força (0 apagada, 1 cheia).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 borda : source_color = vec3(0.70, 0.06, 0.03);
uniform vec3 meio : source_color = vec3(1.0, 0.32, 0.08);
uniform vec3 nucleo : source_color = vec3(1.0, 0.82, 0.42);

varying flat vec2 dela;

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1.0, 0.0)), f.x), mix(sorte(i + vec2(0.0, 1.0)), sorte(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	dela = INSTANCE_CUSTOM.xy;
	vec3 direita = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 cima = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.45));   // deita um pouco para a câmera alta
	vec3 pe = MODEL_MATRIX[3].xyz;
	float larg = length(MODEL_MATRIX[0].xyz);
	float alt = length(MODEL_MATRIX[1].xyz);
	VERTEX = (VIEW_MATRIX * vec4(pe + direita * VERTEX.x * larg + cima * VERTEX.y * alt, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float alto = 1.0 - UV.y;
	float t = TIME * (1.7 + dela.x * 0.7) + dela.x * 40.0;
	float n = ruido(vec2(UV.x * 3.2 + dela.x * 17.0, UV.y * 2.4 + t)) * 0.62 + ruido(vec2(UV.x * 7.0, UV.y * 5.0 + t * 1.8)) * 0.38;
	float x = (UV.x - 0.5) * 2.0 + sin(alto * 4.2 - t * 2.4) * 0.26 * alto;     // a ponta balança
	float gota = 1.0 - abs(x + (n - 0.5) * 0.7 * alto) / max(0.05, 0.78 * pow(1.0 - alto, 0.75) * smoothstep(-0.22, 0.2, alto));
	float corpo = gota + (n - 0.62) * (0.55 + alto) - (1.0 - dela.y) * 1.1;
	float forma = smoothstep(0.0, 0.07, corpo);
	vec3 c = mix(borda, meio, smoothstep(0.16, 0.24, corpo));
	c = mix(c, nucleo, smoothstep(0.50, 0.60, corpo - alto * 0.35));
	ALBEDO = c;
	ALPHA = forma * smoothstep(0.0, 0.10, alto + 0.05) * 0.95;
}
