shader_type spatial;
// Fogo deitado, em volta do centro do quadro (forma "arco_chama"): corte de lâmina em chamas, pião e rajada.
// As línguas saem para fora e ficam para trás do giro.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chama_viva.gdshaderinc"

uniform vec4 cor : source_color = vec4(1.0, 0.27, 0.05, 1.0);
uniform vec4 nucleo : source_color = vec4(1.0, 0.74, 0.34, 1.0);
uniform float idade = 0.0;
uniform float opacidade = 1.0;
uniform float entra = 0.0;
uniform float sai = 0.5;
uniform float raio_m = 2.5;
uniform float arco = 2.3;       // abertura em radianos
uniform float bracos = 1.0;     // quantas lâminas de fogo em volta
uniform float largura_faixa = 0.30;
uniform float r0 = 0.70;        // raio da faixa no começo e no fim da vida (fração do quadro)
uniform float r1 = 0.74;
uniform float varre = 0.45;     // fração da vida em que a ponta percorre o arco
uniform float semente = 0.0;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float ang = atan(q.y, q.x);
	float meio = mix(r0, r1, 1.0 - pow(1.0 - idade, 2.0));
	float fio = 1.0;
	float larga = largura_faixa;
	if (arco < 6.2) {
		float passo = 6.28318 / bracos;
		// 0 na cauda, 1 na ponta da lâmina
		float t = (mod(ang + passo * 0.5, passo) - passo * 0.5) / arco + 0.5;
		float ponta = varre > 0.001 ? min(1.0, 0.25 + idade / varre) : 1.0;
		float cauda = mix(1.0, 0.45, smoothstep(varre, 1.0, idade));
		float k = clamp((ponta - t) / cauda, 0.0, 1.0);                 // 0 na ponta, 1 no fim da cauda
		float gordo = smoothstep(0.0, 0.22, k) * pow(1.0 - k, 0.7);     // fina na ponta, cheia logo atrás, some na cauda
		larga *= 0.25 + 0.95 * gordo;
		fio = smoothstep(0.0, 0.30, gordo) * step(0.0, t) * step(t, 1.0);
	}
	float voltas = max(6.0, floor(6.28318 * r1 * raio_m * 1.1));
	vec2 p = vec2(ang * 0.159155 * voltas - (r - meio) * raio_m * 1.2 + semente, r * raio_m * 1.5 - TIME * 2.6 - idade * 2.0);
	float n = cv_ruido_volta(p, voltas) * 0.6 + cv_ruido_volta(vec2(p.x * 2.0, p.y * 2.3 + 5.0), voltas * 2.0) * 0.4;
	float d = r - meio;
	float cima = d > 0.0 ? d / larga : -d / (larga * 0.45);
	float forca = smoothstep(0.0, max(entra, 0.001), idade + 0.001) * (1.0 - smoothstep(sai, 1.0, idade));
	float forma = n * 1.35 + 0.40 - cima * 1.10 - (1.0 - fio * forca) * 1.3;
	vec4 c = cv_tons(forma, cor.rgb, nucleo.rgb);
	ALBEDO = c.rgb;
	ALPHA = c.a * cor.a * opacidade * 0.96 * (1.0 - smoothstep(0.94, 1.0, r));
	if (ALPHA < 0.01) { discard; }
}
