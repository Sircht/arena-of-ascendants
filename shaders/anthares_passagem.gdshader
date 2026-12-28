shader_type canvas_item;
// Entrada e saída do Duelo Real: a tela apaga em vermelho escuro e se abre num anel de fogo a partir do centro.
uniform float k : hint_range(0.0, 1.0) = 0.0;   // 0 = tapado, 1 = aberto
uniform float proporcao = 1.7778;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.52)) * vec2(proporcao, 1.0);
	float a = atan(p.y, p.x);
	float dente = 0.022 * sin(a * 9.0 + k * 5.0) + 0.014 * sin(a * 23.0 - k * 9.0);
	float d = length(p) + dente;
	float r = k * k * 1.35 - 0.05;
	float fora = smoothstep(r, r + 0.02, d);
	float fogo = exp(-abs(d - r) * 16.0);
	vec3 c = mix(vec3(0.05, 0.0, 0.004), vec3(1.0, 0.24, 0.05), fogo);
	COLOR = vec4(c, max(fora, fogo * 0.9) * (1.0 - smoothstep(0.85, 1.0, k)));
}
