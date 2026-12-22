shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
// Corte: fita da base à ponta da lâmina. UV.x = caminho do golpe, UV.y = base (0) até a ponta (1).
// Mesma leitura do slash_espada aprovado (cabeça quente, cauda que risca), mas cobrindo o fundo
// com a cor do herói para não virar branco em chão claro.
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 nucleo : source_color = vec4(1.0);
uniform float idade = 0.0;
uniform float opacidade = 1.0;
uniform float intensidade = 1.0;
uniform float varre = 0.4;     // fração da vida em que a cabeça cruza o arco
uniform float cauda = 3.0;     // quanto apaga atrás da cabeça
uniform float cobre = 0.92;

float sorteio(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void fragment() {
	float cabeca = smoothstep(0.0, 1.0, clamp(idade / max(varre, 0.01), 0.0, 1.0)) * 1.04;
	float atras = cabeca - UV.x;
	if (atras < 0.0) { discard; }
	float some = 1.0 - smoothstep(varre, 1.0, idade);
	// a fita afina na cauda: vira lua crescente, não leque
	float corpo_lua = exp(-atras * cauda * 0.5) * smoothstep(0.0, 0.5, atras);   // ponta na cabeça e na cauda
	float fino = mix(0.9, 0.2, clamp(corpo_lua * 1.7, 0.0, 1.0));
	float perfil = smoothstep(fino, fino + 0.1, UV.y) * (1.0 - smoothstep(0.95, 1.0, UV.y));
	float risca = smoothstep(idade - 0.25, idade + 0.12, sorteio(floor(UV.y * 20.0)) * 0.85 + 0.15);
	float frente = exp(-atras * 24.0);
	float a = perfil * exp(-atras * cauda * 0.55) * some * mix(1.0, risca, smoothstep(varre * 0.7, 1.0, idade));
	a = clamp(a * cor.a * opacidade * 1.25, 0.0, 1.0);
	if (a < 0.004) { discard; }
	float fio = smoothstep(0.8, 0.92, UV.y) * exp(-atras * 2.6);
	vec3 corpo = cor.rgb * mix(0.55, 1.0, smoothstep(0.1, 0.6, perfil));
	vec3 rgb = mix(corpo, nucleo.rgb, clamp(fio * 0.9 + frente * 0.45, 0.0, 1.0)) * intensidade;
	ALBEDO = rgb * a;
	ALPHA = a * cobre;
}
