shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;

// O eixo +X acompanha o movimento. Cada instância recebe desenho, fase e intensidade.
varying flat vec3 dados;
void vertex() {
	dados = INSTANCE_CUSTOM.xyz;
}

float fio(float d, float largura) {
	float aa = max(fwidth(d), 0.003);
	return 1.0 - smoothstep(largura, largura + aa, abs(d));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = dados.y;
	float u = UV.x;
	float d = length(p);
	float a = atan(p.y, p.x + 0.00001);
	vec3 tinta = COLOR.rgb;
	vec3 aco = vec3(0.68, 0.86, 1.0);
	float corpo = 0.0;
	float luz = 0.0;
	float halo = 0.0;
	float ouro = 0.0;
	if (dados.x < 0.5) {
		// Fio de aço com duas lascas que afinam para trás.
		float y = abs(p.y+0.11*sin(u*5.2)*(1.0-u));
		float ponta = smoothstep(0.0, 0.82, u) * (1.0 - smoothstep(0.86, 1.0, u));
		float g = y - 0.26 * ponta;
		corpo = (1.0 - smoothstep(0.0, 0.10, g)) * ponta;
		luz = fio(y, 0.075 * ponta) * ponta;
		halo = exp(-4.0 * y) * u;
		ouro = fio(y - 0.52 * (1.0-u), 0.018) * sin(3.14159*u) * 0.5;
	} else if (dados.x < 1.5) {
		// Encaixe de lâmina. Quatro pontas douradas só na escolhida pelo Shift.
		float losango = abs(p.x) + abs(p.y);
		corpo = fio(d - 0.61, 0.043) * smoothstep(0.08,0.4,abs(sin(2.0*a)));
		luz = fio(losango - 0.42, 0.028) * 0.8;
		halo = 0.85 * (1.0 - smoothstep(0.0,0.91,d));
		if (t > 0.5) {
			ouro = (1.0 - smoothstep(0.13,0.18,abs(d-0.78)+1.25*min(abs(p.x),abs(p.y))));
		}
	} else if (dados.x < 2.5) {
		// R de frente: crescente largo, com seis gumes embutidos.
		float y = abs(p.y);
		float curva = p.x - 0.64 + 1.52 * p.y*p.y;
		float fim = 1.0 - smoothstep(0.76,0.98,y);
		corpo = (1.0 - smoothstep(0.02,0.48,abs(curva+0.16+0.055*sin(12.0*y)))) * fim;
		luz = fio(curva, 0.048) * fim;
		halo = exp(-3.0 * abs(curva+0.18)) * fim;
		vec2 b = vec2(curva+0.4, fract((p.y+0.87)/0.29)-0.5);
		ouro = (1.0-smoothstep(0.29,0.39,abs(b.x)+abs(b.y)*0.92))*step(y,0.87);
	} else if (dados.x < 3.5) {
		// Tração: filetes convergem na lâmina, no sentido do avanço.
		float y = abs(p.y);
		float fecha = (0.56 + 0.12*sin(6.28*u-t)) * (1.0-u);
		float fade = smoothstep(0.0,0.09,u)*(1.0-smoothstep(0.91,1.0,u));
		corpo = fio(y-fecha,0.045)*fade;
		ouro = fio(y,0.038)*fade;
		luz = fio(y,0.065)*smoothstep(0.2,0.98,fract(u*3.0-t))*fade;
		halo = exp(-5.0*y)*fade;
	} else if (dados.x < 4.5) {
		// Suspensão: seis pontos giram embaixo das lâminas, a 62% do raio.
		float ang = a - t;
		float trecho = fract(ang * 0.95492966 + 0.5) - 0.5;
		float eixo = abs(trecho);
		float arco = d - 0.62;
		ouro = (1.0-smoothstep(0.055,0.08,abs(arco)+eixo*0.88));
		luz = fio(arco,0.009) * (1.0-smoothstep(0.07,0.36,eixo));
		corpo = fio(arco + trecho*0.19,0.023)*(1.0-smoothstep(0.08,0.5,eixo));
		halo = exp(-8.0 * abs(arco))*0.52;
	}
	if (dados.x > 4.5 && dados.x < 5.5) {
		// O pulso percorre o vínculo até a guarda.
		float arco = sin(u*3.14159);
		float y = p.y - arco*(0.36*sin(u*5.4-t*0.56)+0.16);
		float pulso = pow(max(0.,cos(6.283*u-t*1.95)),12.);
		float queda = smoothstep(0.,0.12,u);
		corpo = fio(y,0.028)*queda*(0.56+0.36*u);
		luz = fio(y,0.036)*queda*(0.18+0.78*pulso);
		halo = exp(-abs(y)*7.)*queda*(0.42+pulso);
		ouro = fio(y+0.32*arco*sin(5.*u+t*.48),0.012)*0.32*arco;
	} else if (dados.x >= 5.5) {
		// Fio de energia afunila na ponta. Sem invólucro circular.
		float k = clamp((p.x+0.33)/0.94,0.,1.);
		float cheio = smoothstep(-0.68,-0.18,p.x)*(1.-smoothstep(0.55,0.72,p.x));
		float largura = mix(.32,.012,k);
		float ondula = 0.095*sin(7.*p.x-t)*(1.-k);
		float g = abs(p.y+ondula)-largura;
		float onda = 0.5+0.5*cos(7.*p.x-t);
		corpo = exp(-abs(g)*15.)*cheio;
		luz = fio(g,0.021)*cheio*(0.42+onda*0.56);
		halo = exp(-abs(g)*5.)*cheio*1.36;
		float ponta = abs(p.x-.605)+abs(p.y)*1.28;
		luz += exp(-ponta*14.)*1.45;
		float cauda = smoothstep(-1.,-.42,p.x)*(1.-smoothstep(-.41,.12,p.x));
		float risco = abs(p.y+.16*sin(p.x*4.-t*.53))-.29;
		corpo += fio(risco,.014)*cauda*.7;
	}
	float f = dados.z;
	// Sem janela nas beiras e sem premultiplicar, o halo chegava na borda da
	// placa e o blend_premul_alpha somava a cor mesmo onde o alfa era quase
	// zero: aparecia o quadrado branco translúcido em todas as skills.
	// A janela apaga antes da beira, a janela também manda na cor e o resto descarta.
	vec2 beira = min(UV, vec2(1.0) - UV);
	float janela = smoothstep(0.0, 0.09, min(beira.x, beira.y));
	// Nome diferente do angulo "a" acima: redeclarar quebra a compilacao do
	// shader e o Godot desenha a placa branca no lugar do desenho.
	float alfa_final = clamp(corpo+halo*0.58+luz+ouro,0.0,1.0) * f * janela;
	if (alfa_final < 0.004) { discard; }
	ALBEDO = (tinta*(corpo + halo*0.55) + aco*luz + vec3(1.0,0.66,0.24)*ouro) * f * janela;
	ALPHA = alfa_final;
}
