// AMBIÊNCIA DA ARENA, pós-processo de tela (arena3d/ambiente_arena.gd).
// Lê só o mundo 3D já desenhado (a camada fica abaixo da HUD, que continua nítida e sem cor mexida).
// grade: quanto do color grade entra (0 = imagem crua) | calor: dourado nas luzes, lavanda nas sombras
// vinheta: escurece só os cantos (o centro, onde está o combate, fica igual)
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform float grade = 0.6;
uniform float calor = 0.5;
uniform float saturacao = 1.06;
uniform float vinheta = 0.35;

void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// tom dividido "celestial": sombras puxam para lavanda, luzes para ouro quente
	vec3 sombra = mix(vec3(1.0), vec3(0.96, 0.98, 1.05), calor);
	vec3 luz = mix(vec3(1.0), vec3(1.0, 0.97, 0.88), calor);   // tira o branco chapado e doura
	vec3 g = c * mix(sombra, luz, smoothstep(0.12, 0.8, l));
	float lg = dot(g, vec3(0.299, 0.587, 0.114));
	g = mix(vec3(lg), g, saturacao);
	// curva em S leve: dá corpo sem estourar o branco das lajes
	g = mix(g, g * g * (3.0 - 2.0 * g), 0.12);
	c = mix(c, clamp(g, 0.0, 1.0), grade);
	// vinheta suave: começa longe do centro e não passa de 45% de escurecimento
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.82);
	float borda = smoothstep(0.32, 0.78, length(d));
	c *= mix(vec3(1.0), vec3(0.72, 0.70, 0.76), borda * vinheta);
	COLOR = vec4(c, 1.0);
}
