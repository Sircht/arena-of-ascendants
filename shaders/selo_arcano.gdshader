// Selo arcano procedural no chão (técnica de shader em quad, desenho próprio
// do Aion, sem copiar arte de referência): um quad plano do tamanho exato do
// raio da skill e tudo desenhado por matemática em UV polar.
//   modo 0, Fim das Eras (ult): anel externo contínuo dourado e ciano no raio
//     exato, 12 marcas horárias, anel interno girando ao contrário, agulha
//     central varrendo com pulso de tick a cada marca, revelação angular na
//     canalização e colapso para o centro no fim.
//   modo 1, Bolha de Duração (E): versão simples, 1 anel e 8 ticks.
// Aliado lê dourado e ciano com ticks apontando para fora; inimigo lê
// vermelho e laranja com ticks apontando para dentro (perigo entrando).
// Números editáveis em data/selo_arcano.json. Montagem: arena3d/selo_arcano.gd.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform float modo = 0.0;            // 0 ult completa, 1 bolha simples
uniform float inimigo = 0.0;         // 0 aliado, 1 inimigo
uniform float revelacao = 1.0;       // 0..1 varredura angular de abertura
uniform float colapso = 0.0;         // 0..1 fecha para o centro no fim
uniform float restante = 1.0;        // fração da duração que ainda falta
uniform float marcas = 12.0;         // marcas horárias (12 ult, 8 bolha)
uniform vec3 cor_aliado : source_color = vec3(0.94, 0.75, 0.32);
uniform vec3 cor_aliado_2 : source_color = vec3(0.35, 0.90, 1.0);
uniform vec3 cor_inimigo : source_color = vec3(1.0, 0.25, 0.20);
uniform vec3 cor_inimigo_2 : source_color = vec3(1.0, 0.55, 0.15);
uniform float anel_espessura = 0.035;      // fração do raio
uniform float anel_interno_raio = 0.78;
uniform float giro_interno = -0.35;        // rad/s, sinal contrário ao externo
uniform float giro_externo = 0.12;
uniform float agulha_velocidade = 1.0;     // voltas por duração restante
uniform float pulso_forca = 0.55;
uniform float preenchimento = 0.10;        // alfa do disco interno
uniform float brilho = 1.35;

float faixa(float r, float centro, float meia) {
	return smoothstep(meia, meia * 0.35, abs(r - centro));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float ang = atan(p.y, p.x);                 // -PI..PI
	float volta = fract(ang / 6.28318 + 0.75);  // 0 no topo, sentido horário
	vec3 cor_a = mix(cor_aliado, cor_inimigo, inimigo);
	vec3 cor_b = mix(cor_aliado_2, cor_inimigo_2, inimigo);
	float completo = 1.0 - modo;

	// revelação angular: o selo se desenha varrendo a partir do topo, com a
	// borda da varredura acesa. Colapso: o raio visível encolhe para o centro.
	float limite = 1.0 - colapso;
	float mascara = smoothstep(revelacao, revelacao - 0.03, volta);
	float borda_varredura = faixa(volta, revelacao, 0.012) * step(revelacao, 0.999);
	float mascara_r = smoothstep(limite, limite - 0.02, r);
	float rim_colapso = faixa(r, limite, 0.02) * step(0.001, colapso);

	// pulso de tick: bate uma vez por segundo e acende a marca da vez
	float tick = exp(-fract(TIME) * 6.0);
	float pulso = 1.0 + pulso_forca * tick;

	// anel externo contínuo no raio exato (r = 1 é a borda da skill)
	float anel_ext = faixa(r, 1.0 - anel_espessura, anel_espessura);
	// fio ciano girando devagar por dentro do anel externo
	float fio = faixa(r, 1.0 - anel_espessura * 2.6, anel_espessura * 0.45)
		* (0.45 + 0.55 * smoothstep(0.2, 0.9, 0.5 + 0.5 * sin(ang * 3.0 - TIME * giro_externo * 6.28318)));

	// marcas horárias: distância angular até a marca mais próxima
	float passo = 6.28318 / marcas;
	float d_marca = abs(mod(ang + passo * 0.5, passo) - passo * 0.5);
	float indice = floor((ang + 3.14159) / passo);
	float maior = step(mod(indice, 3.0), 0.5) * completo;   // a cada 3, marca longa (ult)
	float comp_marca = mix(0.10, 0.17, maior);
	float banda_marca = smoothstep(0.97 - comp_marca, 0.97 - comp_marca + 0.02, r)
		* smoothstep(0.985, 0.965, r);
	float marca = smoothstep(0.030, 0.012, d_marca * max(r, 0.001)) * banda_marca;
	// a marca do segundo atual acende com o tick
	float marca_acesa = marca * tick * completo;

	// ticks de direção: dente triangular; aliado aponta para fora, inimigo
	// para dentro. Leitura de perigo sem depender só da cor.
	float dente = abs(fract(volta * marcas) - 0.5) * 2.0;   // 0 no centro do tick
	float r_tick = mix(0.88 + 0.07 * dente, 0.95 - 0.07 * dente, inimigo);
	float tick_dir = smoothstep(0.012, 0.004, abs(r - r_tick)) * step(0.72, dente) * completo * 0.8;

	// anel interno em arcos girando ao contrário (só ult)
	float arcos = step(0.35, fract(volta * 6.0 + TIME * giro_interno));
	float anel_int = faixa(r, anel_interno_raio, anel_espessura * 0.8) * arcos * completo;
	float anel_int2 = faixa(r, anel_interno_raio * 0.72, anel_espessura * 0.5)
		* step(0.5, fract(volta * 12.0 - TIME * giro_interno * 1.7)) * completo;

	// agulha central: varre conforme o tempo restante, com cauda curta
	float ang_agulha = (1.0 - restante) * 6.28318 * agulha_velocidade - 1.5708;
	float d_agulha = abs(mod(ang - ang_agulha + 3.14159, 6.28318) - 3.14159);
	float agulha = smoothstep(0.020, 0.005, d_agulha * max(r, 0.05))
		* smoothstep(0.06, 0.16, r) * smoothstep(0.96, 0.88, r) * completo;
	float cauda = smoothstep(0.55, 0.0, mod(ang_agulha - ang, 6.28318))
		* smoothstep(0.10, 0.5, r) * smoothstep(0.95, 0.7, r) * 0.35 * completo;
	float miolo = faixa(r, 0.045, 0.018) * completo + smoothstep(0.018, 0.0, r);

	// disco interno bem leve, mais forte perto da borda, com raios fracos
	float raios = 0.5 + 0.5 * sin(ang * marcas - TIME * giro_externo * 6.28318);
	float disco = preenchimento * (0.35 + 0.65 * r * r) * (0.7 + 0.3 * raios * completo);

	vec3 cor = cor_a * (anel_ext + marca + tick_dir + miolo)
		+ cor_b * (fio + anel_int + anel_int2 + agulha + cauda + marca_acesa)
		+ cor_a * disco;
	float alfa = clamp(anel_ext + fio * 0.8 + marca + marca_acesa + tick_dir
		+ anel_int + anel_int2 + agulha + cauda + miolo + disco, 0.0, 1.0);
	alfa *= mascara * mascara_r;
	cor += cor_b * (borda_varredura * anel_ext + rim_colapso) * 1.5;
	alfa = clamp(alfa + (borda_varredura * anel_ext + rim_colapso * mascara) * 0.9, 0.0, 1.0);

	ALBEDO = cor * brilho * pulso;
	ALPHA = alfa;
}
