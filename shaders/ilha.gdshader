// Luz da ilha (arena 2D): sol vindo do céu, sombras das nuvens passando e brilho dos cristais e tochas.
// Os números ficam em main.gd (setup_lighting e update_lighting).
shader_type canvas_item;

uniform sampler2D cloud_noise : repeat_enable, filter_linear;
uniform vec2 cloud_off = vec2(0.0);
uniform float cloud_scale = 1100.0;
uniform float cloud_strength = 0.6;
uniform vec4 lights[24];      // xy = posição no mundo, z = raio, w = intensidade
uniform vec4 lcols[24];
uniform int n_lights = 0;
uniform vec2 sun_dir = vec2(0.6, -0.8);
uniform vec2 center = vec2(468.0, 334.0);
uniform float sun_strength = 0.12;
uniform vec3 sun_tint = vec3(1.06, 1.01, 0.93);   // tom da luz de cada mapa (clima.tom no JSON)
uniform float pix = 3.0;      // tamanho do "pixel" das sombras das nuvens e das luzes (px do mundo)

// Líquido estilo Quake (adaptado do shader "Quake-Style Fluid" de Kureca8, CC0, godotshaders.com):
// dentro de cada retângulo de cachoeira a imagem ondula e escorre. A borda vai a zero, sem emenda.
uniform vec4 fluids[8];       // xy = canto (mundo), zw = largura/altura
uniform vec4 fluid_cfg[8];    // x = intensidade (px), y = velocidade, z = proximidade (px), w = queda (px/s)
uniform int n_fluids = 0;
uniform vec2 uv_per_px = vec2(0.0);   // 1 / tamanho da imagem no mundo

varying vec2 wpos;

void vertex() {
	wpos = VERTEX;
}

float cloud_at(vec2 p) {
	float n = texture(cloud_noise, (p + cloud_off) / cloud_scale).r;
	return smoothstep(0.47, 0.66, n);
}

// matriz de Bayer 4x4: faz a borda das sombras em degraus pontilhados, como em pixel art
float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i]) + 0.5) / 16.0;
}

// 0, 1/2 ou 1, com pontilhado na passagem entre os níveis
float steps3(float v, vec2 cell) {
	float q = v * 2.0;
	return (floor(q) + step(bayer4(cell), fract(q))) / 2.0;
}

void fragment() {
	vec4 c = COLOR;  // no Godot 4 o COLOR já vem com a textura
	for (int i = 0; i < 8; i++) {
		if (i >= n_fluids) {
			break;
		}
		vec2 lp = (wpos - fluids[i].xy) / fluids[i].zw;
		if (lp.x > 0.0 && lp.x < 1.0 && lp.y > 0.0 && lp.y < 1.0) {
			float edge = smoothstep(0.0, 0.18, lp.x) * smoothstep(1.0, 0.82, lp.x) * smoothstep(0.0, 0.08, lp.y) * smoothstep(1.0, 0.85, lp.y);
			float t = TIME * fluid_cfg[i].y;
			float cl = fluid_cfg[i].z;
			vec2 q = wpos / cl;
			vec2 off = vec2(sin(t + q.y * 2.0), sin(t + q.x * 2.0) + 0.6 * sin(t * 1.7 - q.y * 3.0 + TIME * fluid_cfg[i].w / cl)) * fluid_cfg[i].x;
			c = vec4(texture(TEXTURE, UV + off * edge * uv_per_px).rgb, c.a);
		}
	}
	vec3 col = c.rgb;
	// luz quente do sol
	col *= sun_tint;
	vec2 rel = wpos - center;
	float sunf = dot(normalize(rel + vec2(0.001)), normalize(sun_dir)) * clamp(length(rel) / 900.0, 0.0, 1.0);
	col *= 1.0 + sun_strength * sunf;
	// sombra das nuvens (azulada), em blocos de "pix" px e só 3 tons
	vec2 cell = floor(wpos / pix);
	vec2 sp = cell * pix;
	float s = steps3(cloud_at(sp), cell);
	col = mix(col, col * vec3(0.6, 0.66, 0.84), s * cloud_strength);
	// cristais, tochas e símbolo do centro
	vec3 add = vec3(0.0);
	for (int i = 0; i < 24; i++) {
		if (i >= n_lights) {
			break;
		}
		vec2 d = sp - lights[i].xy;
		d.y *= 1.6;
		float a = clamp(1.0 - length(d) / lights[i].z, 0.0, 1.0);
		a = floor(a * a * 6.0 + bayer4(cell)) / 6.0;  // luz em faixas, como pixel art
		add += lcols[i].rgb * a * lights[i].w;
	}
	col += add * (0.3 + col);
	COLOR = vec4(col, c.a);
}
