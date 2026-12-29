shader_type spatial;
// Golpe Solar: o sol desenhado no chão (modo 0) e a coluna de luz que cai em cima dele (modo 1).
// Com lua = 1 (skin Guardiã Lunar), o modo 0 desenha a lua crescente do cajado dela no lugar do sol.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform int modo = 0;
uniform int lua = 0;   // 1 = crescente da Guardiã Lunar, 0 = sol da Aurelia normal
uniform vec3 cor : source_color = vec3(1.0, 0.72, 0.2);
uniform vec3 nucleo : source_color = vec3(1.0, 0.96, 0.8);
uniform float forca : hint_range(0.0, 1.0) = 0.0;   // aparece e some
uniform float giro = 0.0;
uniform float queda : hint_range(0.0, 1.0) = 1.0;   // coluna: 0 = ainda no alto, 1 = tocou o chão

void fragment() {
	float luz;
	float a;
	if (modo == 0) {
		vec2 p = (UV - 0.5) * 2.0;
		float d = length(p);
		float ang = atan(p.y, p.x) + giro;
		float ponta = abs(fract(ang * 1.90986) - 0.5) * 2.0;    // 12 raios
		float raio = 0.5 + 0.46 * pow(ponta, 1.6);
		float sol = smoothstep(raio, raio - 0.05, d) * smoothstep(0.42, 0.5, d);
		float disco = smoothstep(0.38, 0.33, d);
		float aro = smoothstep(0.03, 0.012, abs(d - 0.96));
		if (lua == 1) {
			// crescente igual à lâmina do cajado: disco prata com um disco deslocado comendo o miolo,
			// pontas para cima e para a direita, aro fino em volta e uma estrela de quatro pontas no vão
			float c = cos(giro);
			float s = sin(giro);
			vec2 q = mat2(vec2(c, -s), vec2(s, c)) * p;
			float fora = smoothstep(0.66, 0.60, length(q));
			float dentro = smoothstep(0.50, 0.56, length(q - vec2(0.30, 0.20)));
			float crescente = fora * dentro;
			vec2 e = abs(q - vec2(0.48, 0.0));
			float estrela = smoothstep(0.24, 0.03, e.x + e.y * 3.5) * smoothstep(0.24, 0.03, e.y + e.x * 3.5);
			luz = clamp(crescente + aro * 0.7 + estrela, 0.0, 1.0);
			a = clamp(crescente * 0.95 + aro + estrela * 0.9 + 0.08 * step(d, 0.96), 0.0, 0.95);
		} else {
			luz = clamp(disco + aro * 0.6 + sol * 0.35, 0.0, 1.0);
			a = clamp(disco * 0.8 + sol * 0.75 + aro + 0.1 * step(d, 0.96), 0.0, 0.95);
		}
	} else {
		// normal contra a câmera: o miolo fica cheio e a beirada some, sem linha dura
		float beira = pow(min(1.0, abs(dot(normalize(NORMAL), normalize(VIEW))) * 1.7), 1.5);   // 1.7 desconta a câmera vir de cima
		float faixa = 0.8 + 0.2 * sin(UV.x * 75.4 + giro * 5.0);
		float alto = min(1.0, UV.y * 2.0);                       // a lateral do cilindro usa meia folha: 0 em cima, 1 no chão
		luz = beira * alto;
		a = beira * faixa * smoothstep(0.0, 0.65, alto) * step(alto, queda) * 0.85;
	}
	ALBEDO = mix(cor, nucleo, luz);
	ALPHA = a * forca;
}
