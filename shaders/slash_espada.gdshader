shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Slash de espada: fita (trail de 2 pontos, base e ponta da lamina) gerada em
// arena3d/vfx_piloto_3d.gd. UV.x = caminho da varredura (0 comeco, 1 fim do arco),
// UV.y = base da lamina (0) ate a ponta (1). Numeros em data/slash_espada.json.
// Leitura dos videos de referencia: cabeca quase branca varre rapido, nucleo
// quente perto da ponta, cor do heroi atras, cauda apaga e risca ao dissipar.
uniform vec4 cor : source_color = vec4(1.0, 0.55, 0.15, 1.0);
uniform vec4 nucleo : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float idade : hint_range(0.0, 1.0) = 0.0;   // 0 nasce, 1 some (quem anda e o _process do piloto)
uniform float varredura = 0.4;    // fracao da vida em que a cabeca cruza o arco inteiro
uniform float cauda = 3.0;        // quanto a cauda apaga atras da cabeca
uniform float intensidade = 1.3;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float cabeca = clamp(idade / max(varredura, 0.01), 0.0, 1.0);
	cabeca = cabeca * cabeca * (3.0 - 2.0 * cabeca);  // acelera no meio do golpe, freia no fim
	float atras = cabeca - UV.x;
	if (atras < -0.02) { discard; }                    // ainda nao varreu ate aqui
	// cauda: brilho cai atras da cabeca; depois da varredura tudo dissipa junto
	float vida_cauda = exp(-max(atras, 0.0) * cauda);
	float dissipa = 1.0 - smoothstep(varredura, 1.0, idade);
	// perfil da lamina: some na base, nucleo quente perto da ponta, ponta limpa
	float perfil = smoothstep(0.0, 0.38, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	float faixa_nucleo = smoothstep(0.45, 0.78, UV.y) * (1.0 - smoothstep(0.78, 0.98, UV.y));
	// cabeca da varredura e o ponto mais quente do golpe
	float frente = exp(-abs(atras) * 14.0);
	// dissipacao riscada: filetes ao longo do arco somem em tempos diferentes
	float filete = hash(vec2(floor(UV.y * 22.0), 7.0));
	float risca = smoothstep(idade - 0.25, idade + 0.15, filete * 0.85 + 0.15);
	float alpha = perfil * vida_cauda * dissipa * risca * cor.a;
	alpha += frente * perfil * dissipa * 0.9;
	if (alpha < 0.004) { discard; }
	vec3 rgb = mix(cor.rgb, nucleo.rgb, clamp(faixa_nucleo * 0.85 + frente, 0.0, 1.0));
	rgb *= intensidade * (0.75 + frente * 0.9);
	ALBEDO = rgb;
	ALPHA = clamp(alpha, 0.0, 1.0);
	EMISSION = rgb * alpha;
}
