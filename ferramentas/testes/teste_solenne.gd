extends RefCounted
# Solenne: o mesmo tiro fere e cura, um tiro por cano e recarga, raio que atravessa, frasco que muda cura e dano,
# recuo que recarrega e ult que cura e limpa o time (e para se ela for atordoada).

const SL := preload("res://herois/skills_solenne.gd")


static func _grupo(sim, lugares: Array, classes: Array, times: Array) -> Array:
	var saida: Array = []
	for i in classes.size():
		var m = sim.make_fighter(classes[i], sim.CENTER.x + lugares[i].x, i > 0)
		m.y = sim.CENTER.y + lugares[i].y
		m.team = times[i]
		m.slot = i
		m.mods = {}
		m.inv = 0.0
		m.imm = 0.0
		for k in m.cd:
			m.cd[k] = 0.0
		m.maxhp = 10000.0
		m.hp = 5000.0
		m.ax = sim.CENTER.x + 400.0
		m.ay = sim.CENTER.y
		saida.append(m)
	sim.P = saida
	sim.proj = []
	sim.areas = []
	return saida


static func _andar(sim, t: float) -> void:
	for i in ceili(t / sim.DT):
		sim.gtime += sim.DT
		for m in sim.P:
			if m.hp > 0.0:
				sim.upd(m, sim.DT)
			for k in ["pq", "pe", "pr", "ps"]:
				m.set(k, false)
		sim.step_areas()
		sim.step_proj()
		sim.proj = sim.proj.filter(func(p): return not p["dead"])


static func rodar(sim) -> Array:
	var p: Array = []
	var ok := func(cond: bool, txt: String) -> void:
		if not cond:
			p.append("Solenne: " + txt)
	var salvo := [sim.P, sim.mode, sim.gtime, sim.state, sim.obstacles, sim.proj, sim.areas, sim.walls]
	sim.mode = "ffa"
	sim.state = "play"
	sim.obstacles = []
	sim.walls = []
	var B: Dictionary = sim.BAL["solenne"]
	var S: Dictionary = B["skills"]

	# básico: um tiro por cano, depois a recarga
	var g := _grupo(sim, [Vector2.ZERO, Vector2(400, 300)], ["solenne", "brom"], [0, 1])
	var a = g[0]
	a.fire = true
	_andar(sim, 0.02)
	ok.call(sim.proj.size() == int(S["b"]["quantidade"]) and SL.canos(sim, a) == 1.0, "o primeiro cano não soltou os fragmentos: %d" % sim.proj.size())
	ok.call(int(SL.municao(sim, a)["atual"]) == 1, "a faixa não mostrou um cartucho depois do primeiro tiro")
	_andar(sim, float(S["b"]["recarga"]) + 0.02)
	ok.call(SL.canos(sim, a) == 2.0 and a.cd["b"] > 0.9, "o segundo cano não pediu recarga: %.2f" % a.cd["b"])
	var vazia: Dictionary = SL.municao(sim, a)
	ok.call(int(vazia["atual"]) == 0 and float(vazia["enchendo"]) < 0.2, "na recarga, a faixa tinha de aparecer vazia: %s" % vazia)
	a.fire = false
	_andar(sim, 1.1)
	ok.call(int(SL.municao(sim, a)["atual"]) == 2, "a faixa não encheu no fim da recarga")
	a.fire = true
	_andar(sim, 0.02)
	a.fire = false
	_andar(sim, float(S["b"]["recarga_parada"]) + 0.1)
	ok.call(SL.canos(sim, a) == 2.0, "parada, não recarregou sozinha")

	# carta Terceiro Cartucho: limite sobe de 2 para 3 e a faixa mostra 3
	a.mods = {"cartuchos_extra": 1.0}
	ok.call(SL.canos_max(sim, a) == 3.0, "carta não subiu o limite para 3 cartuchos")
	a.chg_t["sl_canos"] = 3.0
	ok.call(int(SL.municao(sim, a)["maximo"]) == 3, "faixa não mostrou 3 cartuchos")
	a.mods = {}

	# o tiro cura o aliado uma vez, passa por ele, sai mais forte e cura ela ao acertar
	g = _grupo(sim, [Vector2.ZERO, Vector2(60, 0), Vector2(120, 0)], ["solenne", "war", "brom"], [0, 0, 1])
	a = g[0]
	a.fire = true
	_andar(sim, 0.02)
	a.fire = false
	_andar(sim, 0.4)
	ok.call(absf(g[1].hp - 5000.0 - maxf(10000.0 * float(S["b"]["cura"]), float(S["b"]["cura_minima"]))) < 1.0, "o aliado não curou uma vez só: %.0f" % (g[1].hp - 5000.0))
	ok.call(absf(a.hp - 5000.0 - maxf(10000.0 * float(B["passiva_cura"]), float(S["b"]["cura_minima_outros"]))) < 1.0, "a passiva não curou ela uma vez: %.0f" % (a.hp - 5000.0))
	var com: float = 5000.0 - g[2].hp
	g = _grupo(sim, [Vector2.ZERO, Vector2(0, 300), Vector2(120, 0)], ["solenne", "war", "brom"], [0, 0, 1])
	g[0].fire = true
	_andar(sim, 0.02)
	g[0].fire = false
	_andar(sim, 0.4)
	var sem: float = 5000.0 - g[2].hp
	ok.call(sem > 0.0 and com > sem * 1.15, "o aliado no caminho não fortaleceu o tiro: %.0f contra %.0f" % [com, sem])
	ok.call(g[0].hp == 5000.0, "tiro comum curou ela")

	# básico: o primeiro aliado cura mais que o segundo, o terceiro não cura, e o mínimo vale para quem tem pouca vida
	g = _grupo(sim, [Vector2.ZERO, Vector2(50, 0), Vector2(90, 0), Vector2(130, 0)], ["solenne", "war", "arc", "mag"], [0, 0, 0, 0])
	for vida in [10000.0, 1000.0]:
		for o in g:
			o.maxhp = vida
			o.hp = vida * 0.5
		g[0].cd["b"] = 0.0
		g[0].fire = true
		_andar(sim, 0.02)
		g[0].fire = false
		_andar(sim, 0.4)
		var b: Dictionary = S["b"]
		ok.call(absf(g[1].hp - vida * 0.5 - maxf(vida * float(b["cura"]), float(b["cura_minima"]))) < 1.0
			and absf(g[2].hp - vida * 0.5 - maxf(vida * float(b["cura_outros"]), float(b["cura_minima_outros"]))) < 1.0
			and g[3].hp == vida * 0.5, "básico com dois aliados curou errado: %.0f, %.0f e %.0f" % [g[1].hp - vida * 0.5, g[2].hp - vida * 0.5, g[3].hp - vida * 0.5])

	# Q: o primeiro aliado cura mais que os outros, e atravessa inimigos
	g = _grupo(sim, [Vector2.ZERO, Vector2(60, 0), Vector2(120, 0), Vector2(180, 0), Vector2(260, 0)], ["solenne", "war", "brom", "arc", "mag"], [0, 0, 1, 0, 1])
	g[0].pq = true
	var pulsos := {}
	for passo in ceili(0.7 / sim.DT):
		_andar(sim, sim.DT)
		for alvo in g:
			if alvo.chg_t.has("fx_cura"):
				pulsos[alvo] = true
	ok.call(absf(g[1].hp - 5000.0 - 10000.0 * float(S["q"]["cura"])) < 1.0 and absf(g[3].hp - 5000.0 - 10000.0 * float(S["q"]["cura_outros"])) < 1.0, "Q curou errado: %.0f e %.0f" % [g[1].hp - 5000.0, g[3].hp - 5000.0])
	ok.call(pulsos.has(g[1]) and pulsos.has(g[3]) and not pulsos.has(g[2]), "Q deve usar o pulso da poção apenas em aliados curados")
	ok.call(g[2].hp < 5000.0 and g[4].hp < 5000.0, "Q não atravessou os dois inimigos")

	# E: cura aos poucos e muda a cura recebida e o dano causado, só dentro da luz
	g = _grupo(sim, [Vector2(-200, 0), Vector2.ZERO, Vector2(40, 0), Vector2(300, 0)], ["solenne", "war", "brom", "mag"], [0, 0, 1, 1])
	a = g[0]
	a.ax = g[1].x
	a.ay = g[1].y
	a.pe = true
	_andar(sim, float(S["e"]["voo"]) + 0.15)
	ok.call(SL.tempo(a, "sl_luz") > 0.0 and g[1].luz_cura_t > 0.0 and g[2].ferida_t > 0.0 and g[2].luz_fraco_t > 0.0, "o frasco não marcou quem está na luz")
	ok.call(g[1].chg_t.has("fx_regen") and not g[1].chg_t.has("fx_cura") and not g[2].chg_t.has("fx_regen"), "a poça deve mostrar regeneração só em quem recupera vida")
	for chave in ["solenne/cura", "solenne/cura_forte"]:
		var receita: Array = sim.fx.EFEITOS.receita(chave)["preparo"]
		ok.call(receita.size() == 1 and receita[0]["tipo"] == "som", "cura instantânea com visual duplicado em " + chave)
	ok.call(g[3].ferida_t <= 0.0 and g[2].luz_cura_t <= 0.0, "a luz pegou quem não devia")
	var v: float = g[1].hp
	sim.curar(g[1], 100.0)
	ok.call(absf(g[1].hp - v - 100.0 * (1.0 + float(S["e"]["cura_extra"]))) < 0.5, "aliado na luz não recebeu a cura a mais: %.1f" % (g[1].hp - v))
	v = g[2].hp
	sim.curar(g[2], 100.0)
	ok.call(absf(g[2].hp - v - 100.0 * (1.0 - float(S["e"]["corta_cura"]))) < 0.5, "inimigo na luz não sofreu a anticura do balance: %.1f" % (g[2].hp - v))
	v = g[3].hp
	var d1: float = sim.dmg(g[0], 100.0, g[2], {"src": "dojo"})["aplicado"]
	var d2: float = sim.dmg(g[0], 100.0, g[3], {"src": "dojo"})["aplicado"]
	ok.call(absf(d1 / d2 - 0.85) < 0.01, "inimigo na luz não bateu 15%% mais fraco: %.2f" % (d1 / d2))
	v = g[1].hp
	_andar(sim, 1.0)
	ok.call(g[1].hp > v + 90.0, "a luz não curou aos poucos: %.0f" % (g[1].hp - v))
	_andar(sim, float(S["e"]["duracao"]) + 0.5)
	ok.call(g[1].luz_cura_t <= 0.0 and g[2].luz_fraco_t <= 0.0 and SL.tempo(a, "sl_luz") <= 0.0, "a luz não acabou")

	# Shift: vai para trás da mira, empurra e recarrega
	g = _grupo(sim, [Vector2.ZERO, Vector2(50, 0)], ["solenne", "brom"], [0, 1])
	a = g[0]
	a.chg_t["sl_canos"] = 1.0
	a.cd["b"] = 0.8
	var x0: float = a.x
	var y0: float = g[1].x
	a.ps = true
	_andar(sim, 0.4)
	ok.call(absf(x0 - a.x - float(S["s"]["distancia"])) < 14.0, "o recuo andou %.0f" % (x0 - a.x))
	ok.call(g[1].hp < 5000.0 and g[1].x > y0 + 15.0 and SL.canos(sim, a) == 2.0 and a.cd["b"] <= 0.0, "o recuo não empurrou ou não recarregou")

	# R: carrega, cura, limpa e fere; atordoada, não sai e devolve metade
	g = _grupo(sim, [Vector2.ZERO, Vector2(80, 0), Vector2(160, 20), Vector2(-90, 0)], ["solenne", "war", "brom", "arc"], [0, 0, 1, 0])
	a = g[0]
	a.ult = 100.0
	a.pr = true
	_andar(sim, 0.5)
	ok.call(SL.carregando(a) and g[2].hp == 5000.0, "a ult saiu sem carregar")
	g[1].stun = 3.0
	g[1].slow = 3.0
	_andar(sim, 0.6)
	ok.call(g[1].hp >= 6790.0 and g[1].stun <= 0.0 and g[1].slow <= 0.0, "a ult não curou e limpou o aliado: %.0f" % (g[1].hp - 5000.0))
	ok.call(g[1].chg_t.has("fx_cura") and not g[3].chg_t.has("fx_cura"), "pulso da ult fora do cone")
	ok.call(g[2].hp < 4850.0 and g[3].hp == 5000.0, "a ult não feriu na frente, ou pegou quem está atrás")
	g = _grupo(sim, [Vector2.ZERO, Vector2(80, 0)], ["solenne", "brom"], [0, 1])
	g[0].ult = 100.0
	g[0].pr = true
	_andar(sim, 0.4)
	sim.cc(g[0], "stun", 0.5, g[1])
	_andar(sim, 1.0)
	ok.call(g[1].hp == 5000.0 and g[0].ult >= 49.0 and g[0].ult < 60.0, "atordoada, a ult saiu ou não devolveu: %.0f" % g[0].ult)

	# mira jogada para trás no meio da carga: o cone acompanha devagar, não vira na hora
	g = _grupo(sim, [Vector2.ZERO, Vector2(80, 0)], ["solenne", "brom"], [0, 1])
	a = g[0]
	a.set_meta("sl_f", 0.0)
	a.chg_t["sl_r"] = 0.9
	a.mira_f = PI
	SL._passo_ult(sim, a, 0.1)
	ok.call(absf(rad_to_deg(absf(a.f)) - float(sim.sk(a, "r")["giro_graus_s"]) * 0.1) < 0.1, "a ult virou %.0f graus em 0,1 s" % rad_to_deg(absf(a.f)))
	SL.zerar(a)

	ok.call("solenne" in sim.ORDER, "não aparece para todos")
	sim.P = salvo[0]
	sim.mode = salvo[1]
	sim.gtime = salvo[2]
	sim.state = salvo[3]
	sim.obstacles = salvo[4]
	sim.proj = salvo[5]
	sim.areas = salvo[6]
	sim.walls = salvo[7]
	return p
