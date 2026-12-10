// Visual da ZONA que fecha (todos contra todos e 3x3): borda de energia verde-água brilhante
// e uma cortina de chamas translúcidas subindo do lado de fora, que vai escurecendo para longe.
// Desenhado num retângulo grande em coordenadas do mundo por mundo/zona_visual.gd.
// Cores e tamanhos: mude os "uniform" abaixo (os valores padrão já são os do jogo).
shader_type canvas_item;
render_mode blend_mix;

uniform vec2 center = vec2(468.0, 334.0);   // centro da zona (mundo)
uniform vec2 rad = vec2(700.0, 420.0);      // raio da ilha (x, y): a zona é uma elipse
uniform float zone_k = 1.0;                 // tamanho atual (1 = ilha inteira)
uniform float urgencia = 0.0;               // 0..1: quanto já fechou (a borda pulsa mais rápido)
uniform float pix = 3.0;                    // tamanho do "pixel" do efeito (px do mundo)

uniform vec3 cor_borda = vec3(0.45, 1.0, 0.85);    // linha brilhante da borda
uniform vec3 cor_chama = vec3(0.25, 0.95, 0.75);   // chamas de energia
uniform vec3 cor_fora = vec3(0.01, 0.07, 0.08);    // escurecido do lado de fora
uniform float altura_chama = 210.0;         // até onde as chamas sobem (px do mundo)
uniform float escuro_fora = 0.7;           // quão escuro fica longe da zona (0..1)

varying vec2 wpos;

void vertex() {
	wpos = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 3.7);
		a *= 0.5;
	}
	return v;
}

// matriz de Bayer 4x4: degraus pontilhados nas transparências, como em pixel art
float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[x + y * 4]) + 0.5) / 16.0;
}

void fragment() {
	// grade de pixels presa ao mundo: o efeito não "treme" quando a câmera anda
	vec2 cell = floor(wpos / pix);
	vec2 p = (cell + 0.5) * pix;
	float k = max(0.05, zone_k);
	vec2 q = (p - center) / (rad * k);
	float u = length(q);
	// distância aproximada até a borda em px do mundo (negativa = dentro da zona)
	vec2 grad = q / max(u, 1e-4) / (rad * k);
	float d = (u - 1.0) / max(length(grad), 1e-6);

	float t = TIME;
	float pulso = 0.5 + 0.5 * sin(t * (4.0 + 7.0 * urgencia));

	// 1) lado de fora: escurece e esverdeia aos poucos
	float fora = smoothstep(0.0, 6.0, d);
	float longe = smoothstep(0.0, 420.0, d);
	vec3 col = cor_fora;
	float a = fora * mix(0.35, escuro_fora, longe);

	// 2) cortina de chamas: ruído esticado na vertical subindo pela tela.
	//    Fica forte perto da borda e some conforme se afasta (altura_chama).
	float sobe = t * 55.0;
	float n1 = fbm(vec2(p.x / 26.0, (p.y + sobe) / 140.0));
	float n2 = fbm(vec2(p.x / 61.0 + 9.0, (p.y + sobe * 0.6) / 230.0));
	float lingua = smoothstep(0.5, 0.85, n1 * 0.7 + n2 * 0.5);
	float queda = exp(-max(d, 0.0) / altura_chama);
	float chama = fora * lingua * queda;
	// faixa fina logo na base das chamas (o "pé" do fogo encostado na borda)
	chama += fora * exp(-max(d, 0.0) / 30.0) * (0.6 + 0.4 * n1);
	chama = clamp(chama, 0.0, 1.0);
	// pontilhado nas transparências em vez de degradê liso
	chama = floor(chama * 5.0 + bayer4(cell)) / 5.0;
	col = mix(col, cor_chama, clamp(chama * 1.3, 0.0, 1.0));
	a = max(a, chama * (0.72 + 0.12 * pulso));

	// 3) linha da borda: bem acesa, com brilho dos dois lados
	float linha = 1.0 - smoothstep(pix * 0.6, pix * 1.6, abs(d));
	float halo = exp(-abs(d) / 10.0) * (0.4 + 0.25 * pulso);
	vec3 borda = mix(cor_chama, cor_borda + 0.25, linha);
	col = mix(col, borda, clamp(linha + halo, 0.0, 1.0));
	a = max(a, linha * 0.95 + halo * 0.7);

	COLOR = vec4(col, clamp(a, 0.0, 1.0));
}
