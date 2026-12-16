extends RefCounted
# Velocidades para mapa 76 m e round 90 s (data/balance.json geral.velocidades).
# Trava identidade: Atlas tanque mais lento, Vesper assassina mais rapida,
# travessia, fuga, perseguicao, dash comum e tempo de projetil basico.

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
	for i in range(herois.size() - 1):
		if float(vel[herois[i]]) >= float(vel[herois[i + 1]]):
			falha.call("ordem de velocidade quebrada entre %s e %s" % [herois[i], herois[i + 1]])
	# Perseguicao: Vesper fecha 10 m no Atlas; Atlas nao fecha na Vesper.
	var fecha := 10.0 / (float(vel["ves"]) - float(vel["atlas"]))
	print("VELOCIDADE perseguicao Vesper fecha 10 m no Atlas em %.1f s; fuga Atlas abre %.1f m em 3 s de Vesper" % [fecha, (float(vel["ves"]) - float(vel["atlas"])) * 3.0])
	if fecha < 3.0 or fecha > 6.0:
		falha.call("Vesper fecha 10 m no Atlas em %.1f s, fora de 3 a 6 s" % fecha)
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
	# Atlas nao tem dash comum: Shift e corrida gradual (Sion), valida a rampa.
	var sa: Dictionary = sim.BAL["atlas"]["skills"]["s"]
	print("VELOCIDADE corrida atlas %.0f -> %.0f px/s em %.1f s recarga %.1f s" % [float(sa.get("velocidade_inicial", 0.0)), float(sa.get("velocidade_maxima", 0.0)), float(sa.get("duracao", 0.0)), float(sa.get("recarga", 0.0))])
	if float(sa.get("velocidade_maxima", 0.0)) <= float(sa.get("velocidade_inicial", 0.0)) + 300.0:
		falha.call("corrida do Atlas sem rampa de velocidade")
	if float(sa.get("duracao", 0.0)) < 1.2 or float(sa.get("recarga", 0.0)) < 8.0:
		falha.call("corrida do Atlas curta demais ou recarga baixa demais")
	# Projetil basico: tempo ate o fim do alcance.
	for h in ["arc", "mag", "dk", "aion"]:
		var s: Dictionary = sim.BAL[h]["skills"]["b"]
		var tempo := float(s.get("alcance", 0.0)) / float(s.get("velocidade", 1.0))
		print("VELOCIDADE projetil %s %.0f px/s alcance %.1f m tempo %.2f s" % [h, float(s.get("velocidade", 0.0)), float(s.get("alcance", 0.0)) / px, tempo])
		if tempo < float(cfg.get("projetil_basico_tempo_min_s", 0.35)) or tempo > float(cfg.get("projetil_basico_tempo_max_s", 0.7)):
			falha.call("projetil basico de %s leva %.2f s" % [h, tempo])
	return problemas
