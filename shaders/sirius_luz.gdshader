shader_type spatial;
// Toda a luz do Sirius e do Raijin numa chamada de desenho: uma placa por brilho, raio, feixe ou aviso.
// COLOR: cor (azul do time, vermelho do inimigo no que é perigo). INSTANCE_CUSTOM: x = força, y = comprimento em metros,
// z = desenho (0 brilho redondo, 1 raio em zigue-zague, 2 faixa de aviso no chão, 3 feixe, 4 anel no chão,
// 6 feixe da ult: w = grossura do miolo, 7 linha de mira, 8 garras, 9 pedaço de rastro: y = onde começa e w = quanto cobre, de 0 a 1,
// 10 esfera de trovão, 11 onda de pressão, 12 lasca, 13 área do Q), w = sorte.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/chao_vivo.gdshaderinc"

uniform vec3 ouro = vec3(1.0, 0.82, 0.36);   // fio dourado, da skin (arena3d/sirius_3d.gd)
varying vec4 dados;
varying vec4 tinta;

void vertex() {
	dados = INSTANCE_CUSTOM;
	tinta = COLOR;
}

// distância até uma linha quebrada que muda de lugar várias vezes por segundo
float zigue(float m, float v, float passo, float amplo, float semente) {
	float t = floor(TIME * 18.0) + semente * 37.0;
	float i = floor(m / passo);
	float f = fract(m / passo);
	float a = ch_sorte(vec2(i, t)).x - 0.5;
	float b = ch_sorte(vec2(i + 1.0, t)).x - 0.5;
	return abs(v - mix(a, b, f) * amplo);
}

void fragment() {
	float forca = dados.x;
	vec3 branco = vec3(0.94, 0.98, 1.0);
	vec3 c = tinta.rgb;
	float a = 0.0;
	float v = UV.y * 2.0 - 1.0;
	float m = UV.x * dados.y;
	float pontas = smoothstep(0.0, 0.06, UV.x) * (1.0 - smoothstep(0.94, 1.0, UV.x));
	if (dados.z < 0.5) {
		vec2 q = UV * 2.0 - 1.0;
		float d = length(q);
		float estrela = max(0.0, 1.0 - abs(q.x * q.y) * 26.0) * (1.0 - d);
		a = pow(max(0.0, 1.0 - d), 2.0) * 0.85 + estrela * 0.6;
		c = mix(c, branco, smoothstep(0.55, 1.0, 1.0 - d));
	} else if (dados.z < 1.5) {
		float d = zigue(m, v, 0.30, 1.1, dados.w);
		float d2 = zigue(m + 3.0, v, 0.17, 1.5, dados.w + 0.5);
		float fio = 1.0 - smoothstep(0.05, 0.13, d);
		float halo = 1.0 - smoothstep(0.0, 0.62, d);
		float ramo = (1.0 - smoothstep(0.03, 0.09, d2)) * step(0.55, ch_sorte(vec2(floor(m / 0.5), floor(TIME * 14.0))).x);
		a = max(fio, max(halo * halo * 0.55, ramo * 0.8)) * pontas;
		c = mix(mix(c, ouro, ramo * 0.8), branco, fio);
	} else if (dados.z < 2.5) {
		// aviso: só o contorno e setas fracas; enche enquanto prepara
		float beira = smoothstep(0.86, 0.95, abs(v));
		float cheio = step(UV.x, forca) * 0.20;
		float seta = smoothstep(0.42, 0.5, abs(fract(m * 0.55 - TIME * 1.4 - abs(v) * 0.35) - 0.5)) * 0.22;
		a = max(beira * 0.85, cheio + seta) * smoothstep(0.0, 0.02, UV.x);
	} else if (dados.z < 3.5) {
		// feixe: a largura da placa é a largura que fere
		float n = ch_ruido(vec2(m * 1.6 - TIME * 26.0, v * 2.2));
		float n2 = ch_ruido(vec2(m * 4.0 - TIME * 40.0, v * 5.0));
		float corpo = 1.0 - smoothstep(0.62, 0.98, abs(v) + (n - 0.5) * 0.35);
		float nucleo = 1.0 - smoothstep(0.18, 0.46, abs(v) + (n2 - 0.5) * 0.25);
		float fio = 1.0 - smoothstep(0.04, 0.14, zigue(m, v, 0.55, 1.5, dados.w));
		a = max(corpo * 0.80, max(nucleo, fio)) * forca * smoothstep(0.0, 0.015, UV.x);
		c = mix(mix(c, ouro, clamp(fio + (n2 - 0.55) * 1.5, 0.0, 1.0) * 0.8), branco, max(nucleo * 0.92, fio * 0.4));
	} else if (dados.z < 4.5) {
		vec2 q = UV * 2.0 - 1.0;
		float d = length(q);
		float aro = smoothstep(0.90, 0.95, d) * (1.0 - smoothstep(0.98, 1.0, d));
		float raio = 1.0 - smoothstep(0.02, 0.07, abs(d - 0.80 - (ch_ruido(vec2(atan(q.y, q.x) * 3.0, floor(TIME * 12.0))) - 0.5) * 0.25));
		a = max(aro * 0.9, raio * 0.65) * step(d, 1.0);
		c = mix(c, branco, raio * 0.6);
	} else if (dados.z > 12.5) {
		// O fio externo marca o alcance real. A corrente corre só por dentro.
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float fase = atan(p.y,p.x) * 3.0 - TIME * 6.0;
		float onda = .5 + .5*cos(fase);
		float borda = smoothstep(.955,.988,r) * (1.0-smoothstep(.992,1.,r));
		float arco = 1.0-smoothstep(.003,.021,abs(r-.924+.038*sin(fase)));
		float luz = pow(onda,4.);
		c = mix(tinta.rgb, branco, luz*.55);
		float sombra = smoothstep(.90,.961,r) * (1.-smoothstep(.961,.984,r));
		c = mix(c,tinta.rgb*.13,sombra*.89);
		a = (borda * (.69+.31*onda) + sombra*.61 + arco*luz*.8 + .12*smoothstep(.63,.96,r))*step(r,1.);
	} else if (dados.z > 11.5) {
		float fio = abs(v) + abs(UV.x-.70) * (UV.x < .70 ? 1.43 : 3.34);
		a = 1. - smoothstep(.63,1.,fio);
		c = mix(c,branco,(1.-smoothstep(.05,.55,fio))*.94);
	} else if (dados.z > 10.5) {
		vec2 p = UV*2.-1.;
		float r = length(p);
		float t = dados.y;
		float ang = atan(p.y,p.x);
		float ruido = ch_ruido(p*4.-t*1.8);
		float faixa = .5+.5*sin(ang*3.+t*5.+ruido*1.3);
		float h = r - (.78+.1*faixa) + .085*(ruido-.5);
		float esp = .028+.104*faixa*(1.-t);
		float borda = 1.-smoothstep(.0,esp,abs(h));
		float vento = smoothstep(-.29,.0,h)*(1.-smoothstep(.0,.04,h));
		c = mix(c,branco,borda*.85);
		a = (borda+.38*vento)*smoothstep(.08,.67,faixa)*smoothstep(t*.65-.4,t*.65,ruido);
	} else if (dados.z > 9.5) {
		// Plasma com filamentos enrolados em torno de um núcleo incandescente.
		vec2 p = (UV*2.-1.)*1.48;
		float r = length(p);
		float ang = atan(p.y,p.x) + 2.9*r - TIME*6.2;
		vec2 fluxo = vec2(cos(ang),sin(ang))*r;
		float n = ch_ruido(fluxo*3.1+dados.w);
		float n2 = ch_ruido(fluxo*6.3-vec2(TIME*1.5,0.));
		float f = .5+.5*cos(ang*3.+n*3.);
		float d = r + .22*(n-.5) + .095*(n2-.5);
		float corpo = 1.-smoothstep(.89,1.,d);
		float casca = 1.-smoothstep(.015,.132,abs(d-.86));
		float fio = 1.-smoothstep(.01,.085,abs(n-.49));
		float nucleo = 1.-smoothstep(.12,.48,d-.14*f);
		float arco = (1.-smoothstep(.0,.035,abs(d-1.08)))*smoothstep(.35,.9,f);
		float halo = 1.-smoothstep(.76,1.41,r);
		c = mix(tinta.rgb*.24,tinta.rgb,clamp(casca+f*.64+halo*.15,0.,1.));
		c = mix(c,ouro,smoothstep(.75,.9,n2)*corpo);
		c = mix(c,branco,clamp(nucleo+arco+corpo*(fio*.84+casca*f*.94),0.,1.));
		a = max(max(corpo,arco),halo*halo*.66);
	} else if (dados.z > 8.5) {
		// rastro contínuo, feito de pedaços: afina e apaga para trás
		float u = dados.y + UV.x * dados.w;
		float n = ch_ruido(vec2(u * 7.0 - TIME * 9.0, v * 1.6 + 3.0)) - 0.5;
		float larg = mix(0.12, 0.92, u * u);
		float q = abs(v + n * 0.30 * (1.0 - u)) / larg;
		float corpo = 1.0 - smoothstep(0.55, 1.0, q);
		float fio = 1.0 - smoothstep(0.06, 0.34, q);
		a = max(corpo * 0.62, fio * 0.95) * smoothstep(0.0, 0.55, u) * forca;
		c = mix(tinta.rgb * vec3(0.35, 0.55, 0.95), branco, fio * u);
	} else if (dados.z > 7.5) {
		// Varredura assimétrica, com dois riscos menores e erosão da cauda.
		float t = dados.y;
		float x = UV.x;
		float n = ch_ruido(vec2(x*5.-t*3., v*4.+dados.w));
		float h = ch_ruido(vec2(x*13.+t*2., v*12.));
		float corpo = 0.;
		float fio = 0.;
		float halo = 0.;
		float fundo = 0.;
		for (int i=-1; i<=1; i++) {
			float j = float(i);
			float y = (v+.048*j+.055)/( .92-.126*abs(j)+.025*j );
			float w = max(0.,1.-y*y);
			float centro = .69-.294*y*y+.185*y+j*.165+(.018*n+.021*h-.019)*w;
			float e = x-centro;
			float esp = (.078-.033*abs(j))*pow(w,.74)*(1.+.36*y);
			float q = abs(e)/(.002+esp);
			float ponta = smoothstep(.0,.11,w);
			float linha = 1.-smoothstep(.05,.58,abs(e-.23*esp)/(.002+esp));
			fio = max(fio,linha*ponta);
			corpo = max(corpo,(1.-smoothstep(.68,1.18,q))*ponta);
			halo = max(halo,max(0.,1.-abs(e)/(.001+.152*w)));
			fundo = max(fundo,smoothstep(-.46*w-.001,0.,e)*(1.-smoothstep(.0,.01,e))*ponta);
		}
		float z = x-.61+.31*v*v-.17*v;
		float raio = 1.-smoothstep(.002,.015,zigue(v*3.,z,.27,.39,dados.w));
		raio *= 1.-smoothstep(.46,.87,abs(v));
		float varre = smoothstep(-.95,-.60,v+t*2.5);
		float desfaz = smoothstep(t*t*1.24-.42,t*t*1.24-.12,.62*n+.38*h+.25*x);
		float vento = fundo*smoothstep(.12,.8,n*.55+.45*h);
		c = mix(tinta.rgb*vec3(.13,.26,.65),tinta.rgb,clamp(halo*.68+corpo*.59,0.,1.));
		c = mix(c,ouro,raio*.86);
		c = mix(c,branco,fio);
		a = max(max(corpo,halo*.44),max(raio,vento*.51))*desfaz*varre*pontas;
	} else if (dados.z > 6.5) {
		// linha de mira: fina e firme, acende até o disparo
		float fio = 1.0 - smoothstep(0.10, 0.45, abs(v));
		a = max(fio, (1.0 - abs(v)) * 0.35) * (0.45 + 0.55 * forca);
		c = mix(c, branco, fio * forca * forca * 0.7);
	} else {
		// feixe da ult: miolo fino, reto e cheio; o brilho em volta vai até a beira que fere
		// nasce fino na boca e abre até a largura inteira em 2,4 m, igual à área que fere (skills_sirius.gd, ABRE_FEIXE)
		float abre = mix(0.16, 1.0, smoothstep(0.0, 1.0, clamp(m / 2.4, 0.0, 1.0)));
		float n = ch_ruido(vec2(m * 1.1 - TIME * 30.0, v * 1.5)) - 0.5;
		float beira = abs(v) / abre;
		float miolo = 1.0 - smoothstep(dados.w * 0.72, dados.w, beira + n * 0.07);
		float halo = pow(max(0.0, 1.0 - beira), 1.6) * 0.62;
		float borda = smoothstep(0.84, 0.92, beira) * (1.0 - smoothstep(0.96, 1.0, beira)) * 0.40;
		float fio = (1.0 - smoothstep(0.03, 0.09, zigue(m, v / abre, 0.7, 1.2, 0.3))) * 0.6;
		a = max(max(miolo, halo), max(borda, fio)) * step(beira, 1.0);
		c = mix(c, branco, max(smoothstep(0.35, 1.0, miolo) * 0.92, fio * 0.4));
		c = mix(c, ouro, fio * (1.0 - miolo) * 0.8);
	}
	if (dados.z < 1.5 || (dados.z > 3.5 && dados.z < 8.5) || dados.z > 9.5) {
		a *= forca;
	}
	if (a < 0.01) {
		discard;
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * tinta.a;
}
