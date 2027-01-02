shader_type spatial;
// Luz do Tekton. Uma placa por linha ou parede, tudo numa chamada de desenho.
// COLOR: cor do time. INSTANCE_CUSTOM: x = força (0 a 1), y = comprimento em metros, z = desenho
// (0 linha no chão, 1 cortina em pé, 2 luz no pé do obelisco, 3 face da pirâmide), w = altura já erguida da pirâmide.
// Skin Grand Circus: o mesmo desenho somado de 10 vira cordão de lâmpadas, cortina listrada, estrela de luz e lona de circo.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

varying vec4 dados;
varying vec4 tinta;
varying float lateral;
varying float circo;

void vertex() {
	dados = INSTANCE_CUSTOM;
	circo = step(9.5, dados.z);
	dados.z -= 10.0 * circo;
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

const vec3 CREME = vec3(1.0, 0.93, 0.80);
const vec3 DOURADO = vec3(1.0, 0.74, 0.26);

// lâmpadas num fio: x = metros ao longo, y = metros do fio. Devolve (vidro aceso, clarão em volta).
vec2 lampadas(vec2 p, float vao, float raio) {
	float k = floor(p.x / vao);
	vec2 q = vec2((fract(p.x / vao) - 0.5) * vao, p.y);
	float pisca = 0.55 + 0.45 * sin(TIME * 5.0 + k * 2.1);
	float d = length(q);
	return vec2(1.0 - smoothstep(raio * 0.8, raio, d), exp(-d * d / (raio * raio * 5.0)) * pisca);
}

// As quatro peças da skin. A cor do time continua mandando: azul é aliado, vermelho é inimigo.
vec4 circense(vec2 uv) {
	float forca = dados.x;
	vec3 c = tinta.rgb;
	float a = 0.0;
	float m = uv.x * dados.y;
	if (dados.z < 0.5) {
		float y = (uv.y - 0.5) * mix(0.55, 1.5, forca);      // a placa tem essa largura (tekton_obeliscos_3d.gd, _linha)
		float fio = 1.0 - smoothstep(0.025, 0.045, abs(y));
		float halo = (1.0 - smoothstep(0.0, 0.24 + 0.46 * forca, abs(y))) * (0.34 + 0.36 * forca);
		vec2 luz = lampadas(vec2(m, y), 0.62, 0.095 + 0.03 * forca);
		c = mix(tinta.rgb, DOURADO, max(fio, luz.y * 0.85));
		c = mix(c, vec3(1.0, 0.97, 0.86), luz.x);
		a = max(max(fio * 0.95, halo), max(luz.x, luz.y * 0.75)) * tinta.a;
	} else if (dados.z < 1.5) {
		// cortina de picadeiro: gomos listrados, barra de ouro em ondas no pé e varão no alto
		float h = 1.0 - uv.y;
		float onda = sin(m * 7.0 + sin(TIME * 3.0 + h * 2.0) * 0.5);
		float listra = smoothstep(-0.12, 0.12, sin(m * 3.5));
		c = mix(tinta.rgb * 0.85, CREME, listra) * (0.78 + 0.24 * onda);
		float barra = 1.0 - smoothstep(0.0, 0.03, h - 0.10 - 0.04 * abs(sin(m * 3.5)));
		float varao = smoothstep(0.90, 0.93, h);
		c = mix(c, DOURADO, max(barra, varao));
		a = clamp(mix(0.78, 0.42, h) + barra * 0.3 + varao * 0.5, 0.0, 1.0) * forca * tinta.a;
	} else if (dados.z < 2.5) {
		// holofote em estrela no pé do malabar
		vec2 p = abs(uv - 0.5) * 2.0;
		float d = sqrt(p.x) + sqrt(p.y);
		float poca = 1.0 - smoothstep(0.10, 0.62, length(p));
		float estrela = 1.0 - smoothstep(0.94, 1.02, d);
		c = mix(tinta.rgb, DOURADO, estrela * 0.55);
		c = mix(c, vec3(1.0, 0.97, 0.86), 1.0 - smoothstep(0.30, 0.80, d));
		a = max(poca * 0.50, estrela * 0.92) * forca * tinta.a;
	} else {
		// face da lona: listras que se juntam na ponta, quinas de ouro com lâmpadas e barrado de bandeirinhas
		float h = uv.y;
		float larg = max(1.0 - h, 0.001);
		float s = lateral / larg;                            // -0,5 a 0,5 de quina a quina, em qualquer altura
		float beira = max(0.0, 0.5 * dados.y * larg - abs(lateral * dados.y));
		float listra = smoothstep(-0.10, 0.10, sin((s * 7.0 + 0.25) * 6.2832));
		float quina = 1.0 - smoothstep(0.05, 0.10, beira);
		float pe = 1.0 - smoothstep(0.014, 0.028, h);
		// bandeirinhas penduradas a meia altura
		float vao = abs(fract(s * 9.0) - 0.5) * 2.0;
		float cai = 0.46 - h;
		float band = step(0.0, cai) * (1.0 - smoothstep(0.0, 0.012, cai - 0.085 * (1.0 - vao)));
		float cordao = 1.0 - smoothstep(0.004, 0.010, abs(h - 0.46));
		vec2 luz = lampadas(vec2(h * 5.0, beira - 0.06), 0.50, 0.10);
		float risco = max(max(quina, pe), max(cordao, band));
		c = mix(tinta.rgb * 0.9, CREME, listra);
		c = mix(c, mix(DOURADO, tinta.rgb * 1.1, band * step(0.5, fract(s * 4.5))), risco);
		c = mix(c, vec3(1.0, 0.97, 0.86), max(luz.x, luz.y * 0.5));
		float aviso = smoothstep(0.0, 0.08, forca) * (1.0 - smoothstep(0.008, 0.055, abs(larg - forca)));
		vec3 alerta = tinta.r > tinta.b ? vec3(1.0, 0.22, 0.04) : DOURADO;
		c = mix(c, alerta, max(aviso, risco * forca * 0.6));
		float lona = mix(0.30, 0.20, h) + 0.06 * listra;     // dá para ver quem está dentro
		a = clamp(lona + risco * 0.60 + max(luz.x, luz.y * 0.4) + aviso * 0.60, 0.0, 1.0) * tinta.a * smoothstep(h, h + 0.025, dados.w * 1.025);
	}
	return vec4(c, clamp(a, 0.0, 1.0));
}

void fragment() {
	if (circo > 0.5) {
		vec4 k = circense(UV);
		if (k.a < 0.004) { discard; }
		ALBEDO = k.rgb;
		ALPHA = k.a;
	} else {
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
}
