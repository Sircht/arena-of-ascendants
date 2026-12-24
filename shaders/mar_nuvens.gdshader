shader_type spatial;
// MAR DE NUVENS embaixo das Ilhas dos Ascendentes (arena3d/mapa_runas.gd). Toda a arte está na pintura
// (ferramentas/mapa/pintar_nuvens.py). Uma camada opaca e duas leituras de textura: a segunda, maior e
// mais lenta, só escurece e clareia em manchas grandes, para a repetição não aparecer.
render_mode unshaded, fog_disabled, shadows_disabled;

uniform sampler2D pintura : source_color, filter_linear_mipmap, repeat_enable;
uniform float lado_m = 96.0;
uniform float vento = 0.5;                 // metros por segundo
uniform vec3 tinta = vec3(0.80, 0.80, 0.78);
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 cor = texture(pintura, (mundo - vec2(vento, 0.12) * TIME) / lado_m).rgb;
	float mancha = textureLod(pintura, (mundo.yx + vec2(0.2 * TIME, 40.0)) / (lado_m * 2.7), 5.0).g;
	cor = mix(vec3(0.15, 0.23, 0.34), cor, 0.66);   // contraste baixo: o fundo nunca disputa com a luta
	ALBEDO = cor * tinta * mix(0.80, 1.14, smoothstep(0.32, 0.62, mancha));
}
