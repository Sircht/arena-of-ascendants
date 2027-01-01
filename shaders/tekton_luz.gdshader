shader_type spatial;
// Luz do Tekton. Uma placa por linha ou parede, tudo numa chamada de desenho.
// COLOR: cor do time. INSTANCE_CUSTOM: x = força (0 a 1), y = comprimento em metros, z = desenho
// (0 linha no chão, 1 cortina em pé, 2 luz no pé do obelisco, 3 face da pirâmide), w = altura já erguida da pirâmide.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

varying vec4 dados;
varying vec4 tinta;
varying float lateral;

void vertex() {
	dados = INSTANCE_CUSTOM;
	lateral = (UV.x - 0.5) * (1.0 - UV.y);
	tinta = COLOR;
	if (dados.z > 2.5) {
		VERTEX.x *= 1.0 - UV.y;        // face em triângulo: a placa fecha em ponta no alto
	}
}

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1.0, 0.0)), f.x), mix(sorte(i + vec2(0.0, 1.0)), sorte(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float forca = dados.x;
	vec3 branco = vec3(1.0, 0.97, 0.86);
	vec3 ouro = vec3(1.0, 0.70, 0.24);
	vec3 c = tinta.rgb;
	float a = 0.0;
	if (dados.z < 0.5) {
		// linha no chão: fio fino que corre; acesa, vira trilho largo de beira roída
		float m = UV.x * dados.y;
		float v = abs(UV.y - 0.5) * 2.0;
		float n = ruido(vec2(m * 3.0 - TIME * 3.0, UV.y * 2.0));
		float fio = 1.0 - smoothstep(0.06 + forca * 0.10, 0.14 + forca * 0.16, v);
		float halo = (1.0 - smoothstep(0.0, 0.45 + forca * 0.5, v + n * 0.35)) * (0.20 + forca * 0.45);
		float pulso = smoothstep(0.80, 1.0, fract(m * 0.28 - TIME * 0.55));
		c = mix(tinta.rgb, branco, fio * (0.35 + 0.5 * forca) + pulso * fio * 0.4);
		a = max(fio * (0.55 + 0.45 * forca + pulso * 0.4), halo) * tinta.a;
	} else if (dados.z < 1.5) {
		// cortina em pé: forte embaixo, some no alto, com três fios de ouro
		float h = 1.0 - UV.y;
		float m = UV.x * dados.y;
		float n = ruido(vec2(m * 1.6, h * 2.6 - TIME * 2.2));
		float corpo = smoothstep(1.0, 0.0, h + n * 0.35);
		float fios = smoothstep(0.93, 1.0, sin(m * 5.2 + sin(h * 5.0 + TIME * 3.0) * 0.6));
		c = mix(tinta.rgb, branco, step(h, 0.05) * 0.8);
		c = mix(c, ouro, fios * 0.8);
		a = clamp(corpo * 0.42 + fios * corpo * 0.5 + step(h, 0.05), 0.0, 1.0) * forca * tinta.a;
	} else if (dados.z < 2.5) {
		// pé do obelisco: clarão em losango, sem aro
		vec2 p = abs(UV - 0.5) * 2.0;
		float d = p.x + p.y;
		float n = ruido(UV * 7.0 + TIME * 0.4);
		a = smoothstep(1.0, 0.1, d + n * 0.25) * forca * tinta.a;
		c = mix(tinta.rgb, branco, smoothstep(0.5, 0.0, d) * 0.5);
	} else {
		// face da pirâmide: quase vidro, com quinas e linhas de construção em ouro
		float h = UV.y;                                  // 0 no pé, 1 na ponta
		float larg = 1.0 - h;
		float x = lateral * dados.y;         // metros a partir do meio
		float beira = max(0.0, 0.5 * dados.y * larg - abs(x));
		float quina = 1.0 - smoothstep(0.05, 0.11, beira);
		float pe = 1.0 - smoothstep(0.012, 0.030, h);
		float obra = 1.0 - smoothstep(0.012, 0.035, abs(abs(x) - (0.62 - h) * dados.y * 0.30));
		obra *= step(h, 0.62);
		float andar = 1.0 - smoothstep(0.004, 0.012, abs(h - 0.34));
		float sobe = smoothstep(0.90, 1.0, 1.0 - abs(fract(h - TIME * 0.22) - 0.5) * 2.0) * 0.5;
		float vidro = 0.11 * larg + 0.025 + sobe * 0.05;
		float risco = max(max(quina, pe), max(obra, andar) * 0.55);
		c = mix(tinta.rgb, ouro, clamp(risco * 1.2, 0.0, 1.0));
		c = mix(c, branco, quina * 0.35 + pe * 0.3);
		// Nas faces, dados.x acompanha os últimos 650 ms com os três cantos intactos.
		float onda = smoothstep(0.0, 0.08, forca) * (1.0 - smoothstep(0.008, 0.055, abs(larg - forca)));
		vec3 alerta = tinta.r > tinta.b ? vec3(1.0, 0.22, 0.04) : ouro;
		c = mix(c, alerta, max(onda, risco * forca));
		a = clamp(vidro + risco * 0.85 + onda * 0.60, 0.0, 1.0) * tinta.a * smoothstep(h, h + 0.025, dados.w * 1.025);
	}
	if (a < 0.004) { discard; }
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
