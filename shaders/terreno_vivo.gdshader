// AMBIÊNCIA DA ARENA: brilho que se mexe por cima do chão (passe extra, somado à cor).
// modo 0 = água (reflexos rolando), 1 = lava (veios que pulsam), 2 = gelo (cintilas).
// Só aparece na face de cima das células; intensidade 0 desliga (arena3d/ambiente_arena.gd).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float escala = 0.25;
uniform int modo = 0;
uniform float intensidade = 0.6;
uniform float velocidade = 1.0;

varying vec3 mundo;
varying float topo;

void vertex() {
	VERTEX += NORMAL * 0.012;   // um fio acima: não briga com o chão no teste de profundidade
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	topo = step(0.5, normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
}

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = mundo.xz * escala;
	float t = TIME * velocidade;
	vec3 c = vec3(0.0);
	if (modo == 0) {
		// dois cortes da textura andando em sentidos opostos: onde as cristas claras se cruzam, brilha
		float a = dot(texture(tex, uv + vec2(t * 0.031, t * 0.017)).rgb, vec3(0.333));
		float b = dot(texture(tex, uv * 1.37 + vec2(-t * 0.022, t * 0.027)).rgb, vec3(0.333));
		float brilho = smoothstep(0.5, 0.72, a) * smoothstep(0.42, 0.66, b);
		c = vec3(0.5, 0.82, 0.88) * (brilho + 0.12 * (0.5 + 0.5 * sin(t * 1.3 + mundo.x * 0.6 + mundo.z * 0.4)));
	} else if (modo == 1) {
		// veios laranja da textura (vermelho bem acima do azul) pulsam em ondas pelo chão
		vec3 s = texture(tex, uv).rgb;
		float veio = smoothstep(0.2, 0.55, s.r - s.b);
		float pulso = 0.5 + 0.5 * sin(t * 2.1 + mundo.x * 0.33 + mundo.z * 0.27);
		c = vec3(1.0, 0.4, 0.07) * veio * (0.25 + 0.75 * pulso);
	} else {
		// cintilas: um ponto por célula de 33 cm, aceso por instantes, em sorteio fixo
		vec2 p = mundo.xz * 3.0;
		vec2 cel = floor(p);
		float r = h(cel);
		vec2 off = vec2(h(cel + 1.3), h(cel + 7.1)) - 0.5;
		float pt = smoothstep(0.1, 0.0, length(fract(p) - 0.5 - off * 0.6));
		float fase = fract(t * 0.4 + r * 9.0);
		float acende = smoothstep(0.0, 0.06, fase) * (1.0 - smoothstep(0.06, 0.22, fase));
		c = vec3(0.85, 0.95, 1.0) * pt * acende * step(0.55, r) * 2.0;
	}
	ALBEDO = c * intensidade * topo;
}
