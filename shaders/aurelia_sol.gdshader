shader_type spatial;
// Golpe Solar: o sol desenhado no chão (modo 0) e a coluna de luz que cai em cima dele (modo 1).
// Com `lua`, o chão mostra a lua crescente facetada da skin Guardiã Lunar no lugar do sol.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform int modo = 0;
uniform vec3 cor : source_color = vec3(1.0, 0.72, 0.2);
uniform vec3 nucleo : source_color = vec3(1.0, 0.96, 0.8);
uniform float forca : hint_range(0.0, 1.0) = 0.0;   // aparece e some
uniform float giro = 0.0;
uniform bool lua = false;
uniform vec3 noite : source_color = vec3(0.09, 0.14, 0.42);   // céu atrás da lua
uniform float queda : hint_range(0.0, 1.0) = 1.0;   // coluna: 0 = ainda no alto, 1 = tocou o chão

// estrela de quatro pontas em c, com meia altura t
float estrela(vec2 p, vec2 c, float t) {
	vec2 q = abs(p - c) / t;
	return smoothstep(1.0, 0.85, pow(q.x, 0.55) + pow(q.y, 0.55));
}

void fragment() {
	float luz;
	float a;
	float ceu = 0.0;
	if (modo == 0 && lua) {
		vec2 p = (UV - 0.5) * 2.0;
		float d = length(p);
		float g = giro * 0.35 - 0.5;                             // balança devagar: a lua continua lida como lua
		p = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * p;
		float fora = length(p) - 0.74;
		float corte = 0.60 - length(p - vec2(0.30, 0.0));
		float dentro = max(fora, corte);                         // negativo dentro da crescente
		float corpo = smoothstep(0.015, -0.015, dentro);
		float ang = atan(p.y, p.x);
		float faceta = fract(sin(floor(ang * 3.5) * 12.9 + floor(length(p) * 6.0 + ang) * 78.2) * 437.5);
		float brilho = exp(-max(dentro, 0.0) * 9.0);
		float estrelas = estrela(p, vec2(0.30, 0.0), 0.26) + estrela(p, vec2(0.62, 0.34), 0.13) + estrela(p, vec2(0.62, -0.34), 0.13);
		float aro = smoothstep(0.03, 0.012, abs(d - 0.96));
		luz = clamp(corpo * (0.62 + 0.38 * faceta) + estrelas + aro * 0.5, 0.0, 1.0);
		ceu = (1.0 - clamp(corpo + estrelas + aro, 0.0, 1.0)) * (1.0 - 0.8 * brilho);
		a = clamp(max(corpo * 0.95, max(estrelas, aro)) + (0.45 + 0.35 * brilho) * step(d, 0.96) * (1.0 - corpo), 0.0, 0.95);
	} else if (modo == 0) {
		vec2 p = (UV - 0.5) * 2.0;
		float d = length(p);
		float ang = atan(p.y, p.x) + giro;
		float ponta = abs(fract(ang * 1.90986) - 0.5) * 2.0;    // 12 raios
		float raio = 0.5 + 0.46 * pow(ponta, 1.6);
		float sol = smoothstep(raio, raio - 0.05, d) * smoothstep(0.42, 0.5, d);
		float disco = smoothstep(0.38, 0.33, d);
		float aro = smoothstep(0.03, 0.012, abs(d - 0.96));
		luz = clamp(disco + aro * 0.6 + sol * 0.35, 0.0, 1.0);
		a = clamp(disco * 0.8 + sol * 0.75 + aro + 0.1 * step(d, 0.96), 0.0, 0.95);
	} else {
		// normal contra a câmera: o miolo fica cheio e a beirada some, sem linha dura
		float beira = pow(min(1.0, abs(dot(normalize(NORMAL), normalize(VIEW))) * 1.7), 1.5);   // 1.7 desconta a câmera vir de cima
		float faixa = 0.8 + 0.2 * sin(UV.x * 75.4 + giro * 5.0);
		float alto = min(1.0, UV.y * 2.0);                       // a lateral do cilindro usa meia folha: 0 em cima, 1 no chão
		luz = beira * alto;
		a = beira * faixa * smoothstep(0.0, 0.65, alto) * step(alto, queda) * 0.85;
	}
	ALBEDO = mix(mix(cor, nucleo, luz), noite, ceu);
	ALPHA = a * forca;
}
