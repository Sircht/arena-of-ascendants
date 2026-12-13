// Terreno e água fora da Zona Juízo Celestial: máscara radial num plano
// logo acima do chão, abaixo de heróis e skills. Não é pós-processo, então
// não pinta personagem, habilidade nem HUD.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform vec2 centro_m = vec2(0.0, 0.0);
uniform vec2 tamanho_m = vec2(66.0, 54.0);
uniform float raio_m = 36.0;
uniform float escurecer = 0.25;
uniform float dessaturar = 0.20;
uniform float tingir_violeta = 0.15;
uniform float fechando = 0.0;
uniform vec3 cor_overlay = vec3(0.78, 0.22, 0.52);

void fragment() {
	vec2 pos = (UV - vec2(0.5)) * tamanho_m;
	float d = length(pos - centro_m);
	float fora = smoothstep(raio_m - 0.04, raio_m + 0.12, d);
	if (fora <= 0.003) {
		discard;
	}
	// Overlay rosa violeta translúcido sobre chão e água, sem amostrar a tela.
	// Mantém a cor própria do mapa reconhecível. A dessaturação é aproximada
	// pela mistura com azul violeta acinzentado em alfa baixo.
	vec3 tinta = mix(cor_overlay * 0.72, cor_overlay, tingir_violeta + dessaturar * 0.5);
	float alfa = fora * clamp(escurecer * 0.85 + tingir_violeta * 0.55 + dessaturar * 0.25, 0.0, 0.30);
	alfa *= 0.99 + 0.01 * sin(TIME * 6.2831853 * 1.05) + fechando * 0.02;
	ALBEDO = tinta;
	ALPHA = clamp(alfa, 0.0, 0.32);
}
