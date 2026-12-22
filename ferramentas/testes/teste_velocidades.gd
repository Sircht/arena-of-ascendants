extends RefCounted
# Velocidades para mapa 76 m e round 90 s (data/balance.json geral.velocidades).
# Numeros vem do balanceador e sao escolha de Christopher, o teste nao cobra
# numero velho fixo. Trava identidade que os numeros novos sustentam: Brom e
# Atlas tanques mais lentos, meio do elenco empatado, Vesper assassina mais
# rapida, travessia, perseguicao, dash comum e tempo de projetil basico.

static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Velocidades: " + s)
	var cfg: Dictionary = sim.BAL.get("geral", {}).get("velocidades", {})
	var px := float(cfg.get("px_por_metro", 24.0))
	var lado := float(cfg.get("mapa_lado_m", 76.0))
	var herois := ["atlas", "brom", "war", "mag", "aion", "dk", "arc", "ves"]
	var vel := {}
	for h in herois:
		var v := float(sim.BAL[h].get("velocidade", 0.0)) / px
		vel[h] = v
		var trav := lado / v
		print("VELOCIDADE %s %.2f m/s travessia %.1f s centro %.1f s" % [sim.BAL[h].get("heroi", h), v, trav, trav / 2.0])
		if trav < float(cfg.get("travessia_min_s", 11.0)) or trav > float(cfg.get("travessia_max_s", 17.5)):
			falha.call("%s atravessa em %.1f s fora da faixa" % [h, trav])
	# Identidade por faixa, sem ordem total rigida: com os numeros do
	# balanceador o meio do elenco empata (Thalion, Nyxar e Lyra iguais,
	# Aion colado), entao empate no meio e escolha, nao defeito.
	# Tanques Brom e Atlas sao os dois mais lentos do elenco.
	var tanque_rapido := maxf(float(vel["brom"]), float(vel["atlas"]))
	for h in ["war", "mag", "aion", "dk", "arc", "ves"]:
		if tanque_rapido >= float(vel[h]):
			falha.call("tanque mais rapido que %s, Brom e Atlas deixaram de ser os mais lentos" % h)
	# Vesper assassina e a mais rapida, sozinha no topo.
	for h in herois:
		if h != "ves" and float(vel["ves"]) <= float(vel[h]):
			falha.call("Vesper deixou de ser a mais rapida, empatada ou atras de %s" % h)
	# Meio do elenco (Thalion, Aion, Nyxar, Lyra) anda junto, faixa estreita
	# de 0,5 m/s: ninguem do meio vira tanque nem assassina so no pe.
	var meio := [float(vel["mag"]), float(vel["aion"]), float(vel["dk"]), float(vel["arc"])]
	if meio.max() - meio.min() > 0.5:
		falha.call("meio do elenco espalhou %.2f m/s, acima da faixa de 0,5 m/s" % (meio.max() - meio.min()))
	# Perseguicao: Vesper fecha 10 m no Atlas so no pe; Atlas nao fecha nela.
	# Com Atlas a 118,8 e Vesper a 158 px/s a diferenca e 1,63 m/s e fechar
	# leva 6,1 s, perseguicao longa de proposito, o blink e a invisibilidade
	# dela encurtam na partida. Faixa coerente de 3 a 7 s, sem reverter o
	# numero que Christopher escolheu no balanceador.
	var diferenca := float(vel["ves"]) - float(vel["atlas"])
	if diferenca < 1.0:
		falha.call("Vesper quase nao ganha do Atlas no pe, diferenca de %.2f m/s" % diferenca)
	var fecha := 10.0 / maxf(diferenca, 0.001)
	print("VELOCIDADE perseguicao Vesper fecha 10 m no Atlas em %.1f s; fuga Atlas abre %.1f m em 3 s de Vesper" % [fecha, diferenca * 3.0])
	if fecha < 3.0 or fecha > 7.0:
		falha.call("Vesper fecha 10 m no Atlas em %.1f s, fora de 3 a 7 s" % fecha)
	# Aion melee rapido sem passar a Vesper.
	var aion_melee := float(vel["aion"]) * float(sim.BAL["aion"]["skills"]["f"].get("velocidade_ponteiro", 1.0))
	print("VELOCIDADE Aion Ponteiro %.2f m/s, Vesper %.2f m/s" % [aion_melee, float(vel["ves"])])
	if aion_melee >= float(vel["ves"]):
		falha.call("Aion melee passa a Vesper")
	# Dash comum por velocidade x duracao.
	for h in ["war", "arc", "dk", "brom"]:
		var s: Dictionary = sim.BAL[h]["skills"]["s"]
		var dist := float(s.get("velocidade", 0.0)) * float(s.get("duracao", 0.0)) / px
		print("VELOCIDADE dash %s %.2f m recarga %.1f s" % [h, dist, float(s.get("recarga", 0.0))])
		if dist < float(cfg.get("dash_comum_min_m", 3.5)) or dist > float(cfg.get("dash_comum_max_m", 5.2)):
			falha.call("dash de %s com %.2f m fora da faixa comum" % [h, dist])
	# Atlas nao tem dash comum: Shift e corrida gradual pelo mouse (Sion),
	# 2,4 s saindo pesado e acelerando ate a velocidade_maxima do balance
	# (400 px/s na escolha de Christopher no PR 181). Valida o comportamento real:
	# rampa de verdade ate o topo, tempo de aceleracao dentro da corrida,
	# controle pelo mouse ligado e giro pesando conforme embala.
	var sa: Dictionary = sim.BAL["atlas"]["skills"]["s"]
	var corrida_ini := float(sa.get("velocidade_inicial", 0.0))
	var corrida_max := float(sa.get("velocidade_maxima", 0.0))
	var corrida_dur := float(sa.get("duracao", 0.0))
	var corrida_acel := float(sa.get("tempo_aceleracao", 0.0))
	print("VELOCIDADE corrida atlas %.0f -> %.0f px/s em %.1f s, aceleracao %.1f s, recarga %.1f s" % [corrida_ini, corrida_max, corrida_dur, corrida_acel, float(sa.get("recarga", 0.0))])
	if corrida_max < corrida_ini * 1.5:
		falha.call("corrida do Atlas sem rampa de velocidade, %.0f -> %.0f px/s" % [corrida_ini, corrida_max])
	if corrida_max < float(sim.BAL["atlas"].get("velocidade", 0.0)) * 3.0:
		falha.call("corrida do Atlas nao embala acima do andar normal")
	if corrida_dur < 2.0 or float(sa.get("recarga", 0.0)) < 8.0:
		falha.call("corrida do Atlas curta demais ou recarga baixa demais")
	if corrida_acel <= 0.0 or corrida_acel > corrida_dur:
		falha.call("tempo de aceleracao da corrida fora da duracao")
	if not bool(sa.get("controle_mouse", false)):
		falha.call("corrida do Atlas sem controle pelo mouse")
	if float(sa.get("giro_final_graus", 0.0)) >= float(sa.get("giro_inicial_graus", 0.0)):
		falha.call("corrida do Atlas nao pesa o giro conforme embala")
	# Projetil basico: tempo ate o fim do alcance.
	for h in ["arc", "mag", "dk", "aion"]:
		var s: Dictionary = sim.BAL[h]["skills"]["b"]
		var tempo := float(s.get("alcance", 0.0)) / float(s.get("velocidade", 1.0))
		if str(s.get("indicador", "")) == "area":
			tempo = float(s.get("atraso", 0.0))   # Boreas: o gelo cai no ponto, o tempo de desvio é a conjuração
		print("VELOCIDADE projetil %s %.0f px/s alcance %.1f m tempo %.2f s" % [h, float(s.get("velocidade", 0.0)), float(s.get("alcance", 0.0)) / px, tempo])
		if tempo < float(cfg.get("projetil_basico_tempo_min_s", 0.35)) or tempo > float(cfg.get("projetil_basico_tempo_max_s", 0.7)):
			falha.call("projetil basico de %s leva %.2f s" % [h, tempo])
	return problemas
