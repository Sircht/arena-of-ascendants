// Selo arcano procedural no chão, desenho próprio do Aion no estilo da
// Arena of Ascendants: estandarte azul royal, dourado pintado em blocos com
// chanfro escuro, gema ciano em losango e agulha espada ponteiro. Quad plano
// do tamanho exato do raio da skill, tudo por matemática em UV polar, sem
// textura e sem copiar arte de referência.
//   modo 0, Fim das Eras (ult): anéis duplos grossos no raio exato, 12 marcas
//     horárias em lâmina com gema, arcos internos em blocos girando ao
//     contrário, medalhão central, agulha espada varrendo com o tempo,
//     revelação angular na canalização e colapso para o centro no fim.
//   modo 1, Bolha de Duração (E): versão simples, 1 anel grosso e 8 gemas.
// Aliado lê azul royal, dourado e ciano com marcas apontando para fora;
// inimigo lê vinho, carmesim e brasa com marcas apontando para dentro.
// Números editáveis em data/selo_arcano.json. Montagem: arena3d/selo_arcano.gd.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform float tempo_local = 0.0;
uniform float lancas=0.0;
uniform float parado = 0.0;
uniform float modo = 0.0;            // 0 ult completa, 1 bolha simples
uniform float inimigo = 0.0;         // 0 aliado, 1 inimigo
uniform float revelacao = 1.0;       // 0..1 varredura angular de abertura
uniform float colapso = 0.0;         // 0..1 fecha para o centro no fim
uniform float restante = 1.0;        // fração da duração que ainda falta
uniform float marcas = 12.0;         // marcas horárias (12 ult, 8 bolha)
uniform vec3 cor_aliado : source_color = vec3(0.91, 0.66, 0.18);    // dourado do estandarte
uniform vec3 cor_aliado_2 : source_color = vec3(0.13, 0.83, 0.93);  // gema ciano
uniform vec3 cor_inimigo : source_color = vec3(0.85, 0.16, 0.22);   // carmesim
uniform vec3 cor_inimigo_2 : source_color = vec3(1.0, 0.55, 0.18);  // brasa
uniform vec3 cor_veu : source_color = vec3(0.04, 0.13, 0.45);       // azul royal profundo
uniform vec3 cor_veu_inimigo : source_color = vec3(0.32, 0.03, 0.14); // vinho
uniform vec3 cor_sombra : source_color = vec3(0.05, 0.04, 0.10);    // chanfro escuro pintado
uniform float anel_espessura = 0.045;      // fração do raio, anel grosso
uniform float anel_interno_raio = 0.74;
uniform float giro_interno = -0.22;        // rad/s, sinal contrário ao externo
uniform float giro_externo = 0.10;
uniform float agulha_velocidade = 1.0;     // voltas por duração restante
uniform float pulso_forca = 0.35;
uniform float preenchimento = 0.34;        // alfa do véu interno
uniform float brilho = 1.0;
uniform float ornamento = 1.0;             // força de gemas, estrelas e medalhão
uniform float halo = 0.35;                 // glow suave ao redor dos anéis

float faixa(float r, float centro, float meia) {
	return smoothstep(meia, meia * 0.30, abs(r - centro));
}

// losango (gema) centrado em c, raios rx e ry, borda suave
float losango(vec2 p, vec2 c, float rx, float ry) {
	vec2 q = abs(p - c) / vec2(rx, ry);
	return smoothstep(1.0, 0.82, q.x + q.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.02) {
		discard;
	}
	float ang = atan(p.y, p.x);                 // -PI..PI
	float volta = fract(ang / 6.28318 + 0.75);  // 0 no topo, sentido horário
	vec3 ouro = mix(cor_aliado, cor_inimigo, inimigo);
	vec3 gema = mix(cor_aliado_2, cor_inimigo_2, inimigo);
	vec3 veu = mix(cor_veu, cor_veu_inimigo, inimigo);
	float completo = 1.0 - modo;
	float e = anel_espessura;

	// revelação angular e colapso para o centro
	float limite = 1.0 - colapso;
	float mascara = mix(smoothstep(revelacao, revelacao - 0.025, volta), 1.0, step(0.999, revelacao));
	float borda_varredura = faixa(volta, revelacao, 0.010) * step(revelacao, 0.999);
	float mascara_r = smoothstep(limite + 0.01, limite - 0.02, r);
	float rim_colapso = faixa(r, limite, 0.025) * step(0.001, colapso);

	// pulso de tick, uma batida por segundo, sem estourar o dourado
	float tick = exp(-fract(tempo_local) * 5.0);
	float pulso = 1.0 + pulso_forca * tick;

	// pintura em blocos: setores angulares e anéis radiais quantizados,
	// como pincelada larga do mapa, nada de gradiente liso de neon
	float setor = floor(volta * marcas * 2.0);
	float bloco = 0.90 + 0.10 * step(0.5, fract(setor * 0.5));
	float pincel = 0.96 + 0.04 * sin(floor(r * 9.0) * 2.7 + setor * 1.3);

	// véu interno azul violeta: mais denso na borda, respiro no centro,
	// facetas pintadas girando bem devagar
	float faceta = 0.84 + 0.16 * step(0.5, fract(volta * marcas + tempo_local * giro_externo * 0.5));
	float disco = preenchimento * smoothstep(0.03, 0.98, r) * faceta
		* (0.78 + 0.22 * r);
	float disco_centro = preenchimento * 0.55 * smoothstep(0.55, 0.0, r);

	// anel externo duplo e grosso no raio exato: chanfro escuro por fora,
	// banda dourada em blocos, fio de gema, respiro escuro e segundo fio
	// dourado fino. A borda externa é a borda real da skill.
	float chanfro_ext = faixa(r, 1.0 - e * 0.18, e * 0.30);
	float banda = faixa(r, 1.0 - e * 0.95, e * 0.72);
	float fio_gema = faixa(r, 1.0 - e * 1.95, e * 0.26)
		* (0.65 + 0.35 * sin(ang * 3.0 - tempo_local * giro_externo * 6.28318));
	float respiro = faixa(r, 1.0 - e * 2.45, e * 0.30);
	float fio_ouro = faixa(r, 1.0 - e * 2.95, e * 0.30) * completo;
	float halo_ext = faixa(r, 1.0 - e * 1.1, e * 2.6) * halo;

	// marcas horárias em lâmina: ponta fina para fora no aliado e para
	// dentro no inimigo, corpo largo no meio, como ponteiro de espada
	float passo = 6.28318 / marcas;
	float d_marca = abs(mod(ang + passo * 0.5, passo) - passo * 0.5);
	float indice = floor((ang + 3.14159) / passo);
	float maior = step(mod(indice, 3.0), 0.5) * completo;
	float r_ponta = mix(0.985, 0.80, inimigo);
	float r_base = mix(mix(0.845, 0.78, maior), 0.975, inimigo);
	float t_lamina = clamp((r - min(r_ponta, r_base)) / max(0.001, abs(r_ponta - r_base)), 0.0, 1.0);
	float perfil = sin(t_lamina * 3.14159);            // largo no meio, ponta nas pontas
	float largura_lamina = mix(0.010, 0.030, perfil) * mix(1.0, 1.45, maior);
	float na_banda = step(min(r_ponta, r_base), r) * step(r, max(r_ponta, r_base));
	float lamina = smoothstep(largura_lamina, largura_lamina * 0.45, d_marca * max(r, 0.05)) * na_banda;
	float lamina_chanfro = smoothstep(largura_lamina * 1.9, largura_lamina * 1.1, d_marca * max(r, 0.05)) * na_banda;
	float marca_acesa = lamina * tick * completo;

	// gemas losango cravadas no anel, uma por marca, maiores nas cardeais:
	// armação dourada escura atrás, gema ciano e núcleo branco pequeno
	float r_gema = 1.0 - e * 0.95;
	vec2 centro_gema = vec2(cos(ang - mod(ang + passo * 0.5, passo) + passo * 0.5),
		sin(ang - mod(ang + passo * 0.5, passo) + passo * 0.5)) * r_gema;
	float tam_gema = mix(0.030, 0.052, maior) * ornamento;
	float gema_armacao = losango(p, centro_gema, tam_gema * 1.55, tam_gema * 1.55);
	float gema_pedra = losango(p, centro_gema, tam_gema, tam_gema);
	float gema_nucleo = losango(p, centro_gema, tam_gema * 0.42, tam_gema * 0.42);

	float halo_int = faixa(r, anel_interno_raio, e * 2.2) * halo * completo;

	// agulha espada ponteiro: lâmina dourada afunilando, fio de gema no
	// centro da lâmina, contrapeso losango atrás e rastro suave de véu
	float ang_agulha = mix(1.0 - restante,colapso*colapso,parado) * 6.28318 * agulha_velocidade - 1.5708;
	float d_agulha = abs(mod(ang - ang_agulha + 3.14159, 6.28318) - 3.14159);
	float afunila = mix(0.080, 0.010, smoothstep(0.10, 0.92, r));
	float espada = smoothstep(afunila, afunila * 0.4, d_agulha * max(r, 0.05))
		* smoothstep(0.05, 0.14, r) * smoothstep(0.97, 0.90, r) * completo;
	float espada_fio = smoothstep(0.006, 0.002, d_agulha * max(r, 0.05))
		* smoothstep(0.10, 0.25, r) * smoothstep(0.94, 0.86, r) * completo;
	vec2 centro_contra = vec2(cos(ang_agulha + 3.14159), sin(ang_agulha + 3.14159)) * 0.17;
	float contrapeso = losango(p, centro_contra, 0.045, 0.045) * completo;
	float rastro = smoothstep(0.65, 0.0, mod(ang_agulha - ang, 6.28318))
		* smoothstep(0.12, 0.55, r) * smoothstep(0.95, 0.68, r) * 0.30 * completo;

	// medalhão central do estandarte: disco royal, aro dourado grosso,
	// gema losango e ponta em V para baixo, como a ponta do banner
	float medalhao_veu = smoothstep(0.185, 0.170, r) * completo;
	float medalhao_aro = faixa(r, 0.185, 0.032) * completo;
	float medalhao_gema = losango(p, vec2(0.0), 0.078, 0.104) * ornamento;
	float medalhao_nucleo = losango(p, vec2(0.0), 0.032, 0.044) * ornamento;
	float ponta_v = smoothstep(0.035, 0.012, abs(p.x) + max(0.0, -p.y - 0.15) * 0.55)
		* step(-0.30, p.y) * step(p.y, -0.14) * completo * ornamento;
	float miolo_bolha = faixa(r, 0.055, 0.022) * modo
		+ losango(p, vec2(0.0), 0.034, 0.034) * modo * ornamento;

	// estrelas de quatro pontas piscando nas marcas maiores, bem discretas
	float estrela = pow(max(0.0, cos(d_marca * marcas * 0.5)), 24.0)
		* faixa(r, 0.90, 0.055) * maior * (0.35 + 0.65 * tick) * ornamento;

	// composição em camadas pintadas: véu, chanfros escuros, dourado em
	// blocos, gema por cima. Nada de amarelo chapado nem linha fina solta.
	vec3 cor = mix(veu, gema, rastro * 0.45);
	float alfa = clamp(disco + disco_centro + rastro * 0.55, 0.0, 1.0);
	cor = mix(cor, veu * 0.72, medalhao_veu);
	alfa = clamp(alfa + medalhao_veu * 0.92, 0.0, 1.0);

	float escuros = clamp(chanfro_ext + respiro + lamina_chanfro
		+ gema_armacao, 0.0, 1.0);
	cor = mix(cor, cor_sombra, escuros * 0.92);
	alfa = clamp(alfa + escuros, 0.0, 1.0);

	float dourados = clamp(banda + fio_ouro + lamina + espada
		+ medalhao_aro + ponta_v + miolo_bolha * 0.6, 0.0, 1.0);
	vec3 ouro_pintado = ouro * bloco * pincel * pulso;
	// luz alta no topo da banda, sombra embaixo: metal pintado, não neon
	ouro_pintado *= 0.82 + 0.36 * smoothstep(-0.9, 0.9, p.y);
	cor = mix(cor, ouro_pintado, dourados);
	alfa = clamp(alfa + dourados, 0.0, 1.0);

	float gemas = clamp(fio_gema + gema_pedra + espada_fio + contrapeso
		+ medalhao_gema + marca_acesa + estrela, 0.0, 1.0);
	cor = mix(cor, gema * (0.85 + 0.45 * tick * completo), gemas);
	alfa = clamp(alfa + gemas, 0.0, 1.0);

	float nucleos = clamp(gema_nucleo + medalhao_nucleo, 0.0, 1.0);
	cor = mix(cor, vec3(1.0, 0.98, 0.92), nucleos * 0.9);
	alfa = clamp(alfa + nucleos, 0.0, 1.0);

	// halo suave por cima, fraco, só para assentar no mapa pintado
	cor += (ouro * halo_ext + gema * halo_int) * 0.55;
	alfa = clamp(alfa + (halo_ext + halo_int) * 0.35, 0.0, 1.0);

	alfa *= mascara * mascara_r;
	cor += gema * (borda_varredura * banda + rim_colapso) * 1.2;
	alfa = clamp(alfa + (borda_varredura * banda + rim_colapso * mascara) * 0.9, 0.0, 1.0);

	float contador = faixa(r,0.908,0.008)*step(fract(volta+0.25),restante);
	float trava = parado*(1.0-smoothstep(0.,0.12,tempo_local));
	float fratura = faixa(r,0.23+tempo_local*5.8,0.024)*trava;
	float pulso_final = parado*faixa(r,0.9*(1.-colapso),0.032)*sin(colapso*3.14159);
	float acento = max(contador*parado,max(fratura,pulso_final));
	cor = mix(cor,mix(cor_aliado_2,cor_inimigo_2,inimigo),acento);
	alfa = max(alfa,acento*.84);
	float interior = 1.-smoothstep(.78,.92,r);
	alfa *= 1.-interior*(.79*lancas+.37*parado+.25*modo);
	cor *= 1.-interior*lancas*.38;
	ALBEDO = cor * brilho;
	ALPHA = alfa;
}
