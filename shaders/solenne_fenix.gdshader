shader_type spatial;
// Fênix da ult da Solenne na skin Arauto da Fênix. voando = false: deitada no cone de mira, surge em manchas enquanto
// a ult carrega, com a beira do cone em fogo. voando = true: a mesma ave bate asa no disparo e se desfaz em brasa.
// Desenho: assets/solenne/fenix_ult.png (vermelho = tom, verde = brilho). A área de verdade é sempre a da beira acesa.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform sampler2D desenho : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool voando = false;
uniform vec3 fundo : source_color = vec3(0.42, 0.05, 0.03);
uniform vec3 cor : source_color = vec3(1.0, 0.42, 0.07);
uniform vec3 nucleo : source_color = vec3(1.0, 0.92, 0.58);
uniform float forca : hint_range(0.0, 1.0) = 0.0;      // quanto da carga já foi
uniform float clarao : hint_range(0.0, 1.0) = 0.0;     // o tiro saiu: tudo aceso, sumindo
uniform float presenca : hint_range(0.0, 1.0) = 0.55;   // força do cone em volta da ave; maior para quem vai levar
uniform float raio_m = 11.0;
uniform float meio_arco = 0.61;
uniform float voo : hint_range(0.0, 1.0) = 0.0;        // 0 sai da arma, 1 já se desfez

uniform float bate = 0.0;                              // batida de asa pelo relógio, para a ave que voa sem parar

const float MEIA = 0.60;                               // metade da largura do desenho, igual em fenix_ult.py

vec3 tres(float t) {
	return mix(mix(fundo, cor, clamp(t * 2.0, 0.0, 1.0)), nucleo, clamp(t * 2.0 - 1.0, 0.0, 1.0));
}

void vertex() {
	if (voando) {
		float asa = abs(VERTEX.z);
		VERTEX.y += asa * asa * 1.15 * cos(voo * 11.0 + TIME * bate) * (1.0 - voo * 0.4) + asa * 0.10;
	}
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float d = length(q);
	vec2 uv = vec2(q.x, q.y / (2.0 * MEIA) + 0.5);
	float cabe = step(0.0, q.x) * step(abs(q.y), MEIA);
	vec4 ave = texture(desenho, uv) * cabe;
	vec2 p = q * raio_m;
	if (voando) {
		float n = ch_ruido(q * 9.0 + vec2(-TIME * 2.0, 0.0)) * 0.6 + ch_ruido(q * 21.0) * 0.4;
		float some = smoothstep(0.45, 1.0, voo) * 1.15;
		float resta = n - some + (q.x - 0.5) * 0.25;       // a cauda se desfaz primeiro
		if (ave.a < 0.02 || resta < 0.0) { discard; }
		float brasa = step(resta, 0.10) * step(0.01, some);
		ALBEDO = mix(tres(min(1.0, ave.r * 0.9 + 0.22 + ave.g * 0.2)), nucleo, brasa) * 1.12;
		ALPHA = ave.a * 0.95 * smoothstep(0.0, 0.08, voo);
	} else {
		float a = atan(q.y, q.x);
		float dentro = min((meio_arco - abs(a)) * d, 0.97 - d) * raio_m;      // metros até a beira do cone
		if (dentro < 0.0 || d < 0.03) { discard; }
		float n = ch_ruido(vec2(p.x * 1.3 - TIME * 3.2, p.y * 1.3));
		float n2 = ch_ruido(p * 3.1 + vec2(-TIME * 4.5, 0.0));
		// a ave surge em manchas irregulares: o mesmo desfazer do fim do voo, ao contrário, pronto quando a carga termina
		float manchas = ch_ruido(q * 9.0) * 0.6 + ch_ruido(q * 21.0) * 0.4 + (q.x - 0.5) * 0.25;
		float nasce = max(forca, step(0.001, clarao)) * 1.18 - manchas;
		float beira = step(nasce, 0.10) * step(forca, 0.97) * step(clarao, 0.0);
		// no disparo a ave do chão se apaga depressa: quem voa é a outra
		ave.a *= step(0.0, nasce) * (clarao > 0.0 ? smoothstep(0.72, 1.0, clarao) : 1.0);
		// chão: brasa escura, mais quente perto da beira
		float quente = exp(-dentro * 1.5);
		vec3 c = mix(fundo * 0.45, fundo, step(0.52, n * 0.6 + n2 * 0.4));
		float al = 0.38;
		// línguas de fogo que nascem da beira para dentro, em corte seco
		float lingua = quente + (n * 0.6 + n2 * 0.4 - 0.5) * 0.75;
		c = mix(c, cor, step(0.52, lingua));
		al = mix(al, 0.80, step(0.52, lingua));
		c = mix(c, nucleo, step(0.93, lingua));
		// fagulhas correndo para fora
		vec2 g = vec2(p.x * 1.1 - TIME * 3.4, p.y * 1.6);
		vec2 s = ch_sorte(floor(g));
		float fag = step(length((fract(g) - 0.25 - s * 0.5) * vec2(0.6, 1.0)), 0.07) * step(0.66, s.x);
		c = mix(c, nucleo, fag);
		al = mix(al, 0.9, fag);
		// o cone fica discreto; a ave é que aparece, com uma onda de luz correndo nas penas
		float fio = step(dentro, 0.10);
		c = mix(c, nucleo, fio);
		al = max(al, fio * 0.95) * presenca;
		float onda = pow(max(0.0, sin(d * 9.0 - TIME * 7.0)), 5.0);
		float tom = ave.r + (onda * 0.22 + ave.g * 0.10) * step(0.10, ave.r);
		c = mix(c, mix(tres(clamp(tom, 0.0, 1.0)), nucleo, beira), ave.a);
		al = mix(al, 0.94, ave.a);
		ALBEDO = c;
		ALPHA = al * (clarao > 0.0 ? smoothstep(0.0, 0.75, clarao) : smoothstep(0.0, 0.05, forca));
	}
	if (ALPHA < 0.01) { discard; }
}
