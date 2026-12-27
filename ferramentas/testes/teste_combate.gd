extends RefCounted
# Testes das regras de combate (dano, bloqueio, parry, esquiva, armadura, CC, frio, abates e ult).
# Usa a simulação de ferramentas/testar.gd. Cada teste cria lutadores novos, perto um do outro e de times diferentes.
# Devolve a lista de problemas (vazia = tudo certo).

const GUARDAR := ["P", "mode", "mstats", "combo_n", "combo_left", "best_combo", "gtime", "team_kills", "feed", "streak_n", "streak_t", "last_hit", "txt"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	# guarda o estado global que os testes mexem
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v
	var adm_god = sim.adm.get("god", false)
	sim.adm["god"] = false
	sim.mode = "1x1"
	sim.mstats = {}
	var testes := 0
	var falha := func(s: String): problemas.append("Combate: " + s)

	# 1. dano simples tira vida
	testes += 1
	var d := _dupla(sim)
	var a = d[0]
	var b = d[1]
	var hp0: float = b.hp
	sim.dmg(b, 10.0, a)
	if not is_equal_approx(b.hp, hp0 - 10.0):
		falha.call("dano simples: vida %.1f -> %.1f (esperado -10)" % [hp0, b.hp])

	# 2. morto não toma dano (nem morre de novo)
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.hp = 0.0
	sim.dmg(b, 30.0, a)
	if b.hp != 0.0 or b.deaths != 0 or a.kills != 0:
		falha.call("morto tomou dano ou morreu de novo (hp %.1f, mortes %d, abates %d)" % [b.hp, b.deaths, a.kills])

	# 3. bloqueio de frente reduz pelo dano_bloqueado do E
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.blk = true
	b.blk_t = 0.0
	b.f = atan2(a.y - b.y, a.x - b.x)  # olhando para o atacante
	hp0 = b.hp
	var fator := float(sim.sk(b, "e").get("dano_bloqueado", 0.15))
	sim.dmg(b, 20.0, a)
	if not is_equal_approx(hp0 - b.hp, 20.0 * fator):
		falha.call("bloqueio de frente: tirou %.2f (esperado %.2f)" % [hp0 - b.hp, 20.0 * fator])

	# 4. bloqueio de costas não reduz
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.blk = true
	b.blk_t = 0.0
	b.f = atan2(a.y - b.y, a.x - b.x) + PI  # de costas para o atacante
	hp0 = b.hp
	sim.dmg(b, 20.0, a)
	if not is_equal_approx(hp0 - b.hp, 20.0):
		falha.call("bloqueio de costas: tirou %.2f (esperado 20)" % (hp0 - b.hp))

	# 5. parry (blk_t > 0) atordoa o atacante e não tira vida
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.blk = true
	b.blk_t = 0.2
	b.f = atan2(a.y - b.y, a.x - b.x)
	hp0 = b.hp
	sim.dmg(b, 20.0, a)
	if b.hp != hp0:
		falha.call("parry tirou vida (%.1f -> %.1f)" % [hp0, b.hp])
	if a.stun <= 0.0:
		falha.call("parry não atordoou o atacante")

	# 6. esquiva (inv > 0) não tira vida
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.inv = 0.5
	hp0 = b.hp
	sim.dmg(b, 25.0, a)
	if b.hp != hp0:
		falha.call("esquiva tirou vida (%.1f -> %.1f)" % [hp0, b.hp])

	# 7. armadura ignora atordoamento e empurrão (mas toma o dano)
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.armor = 1.0
	hp0 = b.hp
	sim.dmg(b, 10.0, a, {"stun": 1.0, "kb": 400.0, "ka": 0.0})
	if b.stun > 0.0 or b.kx != 0.0 or b.ky != 0.0:
		falha.call("armadura não segurou (atordoado %.2f, empurrão %.1f/%.1f)" % [b.stun, b.kx, b.ky])
	if not is_equal_approx(b.hp, hp0 - 10.0):
		falha.call("armadura mudou o dano (%.1f -> %.1f)" % [hp0, b.hp])
	# controle: sem armadura o mesmo golpe atordoa e empurra
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	sim.dmg(b, 10.0, a, {"stun": 1.0, "kb": 400.0, "ka": 0.0})
	if b.stun <= 0.0 or b.kx <= 0.0:
		falha.call("sem armadura o golpe não atordoou/empurrou (atordoado %.2f, empurrão %.1f)" % [b.stun, b.kx])

	# 8. imunidade impede controle seguido
	testes += 1
	d = _dupla(sim)
	b = d[1]
	sim.cc(b, "stun", 1.0)
	if b.stun <= 0.0 or b.imm <= 0.0:
		falha.call("primeiro atordoamento não pegou ou não deu imunidade")
	sim.cc(b, "root", 1.0)
	sim.cc(b, "frz", 1.0)
	if b.root > 0.0 or b.frz > 0.0:
		falha.call("imunidade não impediu o controle seguido (preso %.2f, congelado %.2f)" % [b.root, b.frz])

	# 9. frio 3x congela (2x não)
	testes += 1
	d = _dupla(sim)
	b = d[1]
	sim.add_cold(b, 1.0)
	sim.add_cold(b, 1.0)
	if b.frz > 0.0:
		falha.call("congelou com só 2 de frio")
	sim.add_cold(b, 1.0)
	if b.frz <= 0.0:
		falha.call("3 de frio não congelou")

	# 10. morte soma mortes e abates
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.hp = 5.0
	sim.dmg(b, 50.0, a)
	if b.deaths != 1 or a.kills != 1:
		falha.call("abate não contou (mortes %d, abates %d)" % [b.deaths, a.kills])

	# 11. assistência conta dentro da janela (e não fora)
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	var ajuda = sim.make_fighter("war", 560.0, false)
	ajuda.team = a.team
	var velho = sim.make_fighter("war", 520.0, false)
	velho.team = a.team
	var janela := float(sim.gv("janela_assistencia", 8.0))
	sim.gtime = 1000.0
	sim.dmg(b, 5.0, velho)
	sim.gtime = 1000.0 + janela * 0.5
	sim.dmg(b, 5.0, ajuda)
	sim.gtime = 1000.0 + janela + 1.0  # "velho" já saiu da janela, "ajuda" ainda não
	b.hp = 5.0
	sim.dmg(b, 50.0, a)
	if ajuda.assists != 1:
		falha.call("assistência dentro da janela não contou (%d)" % ajuda.assists)
	if velho.assists != 0:
		falha.call("assistência fora da janela contou (%d)" % velho.assists)
	if a.assists != 0 or a.kills != 1:
		falha.call("quem matou ganhou assistência ou não ganhou o abate (abates %d, assist. %d)" % [a.kills, a.assists])

	# 12. dano enche a ult do atacante e do alvo
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	a.ult = 0.0
	b.ult = 0.0
	sim.dmg(b, 10.0, a)
	if a.ult <= 0.0:
		falha.call("dano não encheu a ult do atacante")
	if b.ult <= 0.0:
		falha.call("dano não encheu a ult do alvo")

	# 13. abate entra no feed com a habilidade; o último golpe marca a linha e liga a câmera lenta
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	a.last_cast = "q"
	sim.dmg(b, b.hp + 50.0, a, {"src": "q", "tipo_dano": "verdadeiro", "sem_escala": true})
	if sim.feed.is_empty() or sim.feed[0]["v"] != b or sim.feed[0]["k"] != a:
		falha.call("abate não entrou no feed com quem matou e quem caiu")
	elif str(sim.feed[0]["src"]) != "q":
		falha.call("feed: habilidade do abate '%s' (esperado 'q')" % str(sim.feed[0]["src"]))
	else:
		if sim.ultimo_abatido() != b:
			falha.call("ultimo_abatido() não achou quem acabou de cair")
		sim.fx.slow_t = 0.0
		sim.fx.slow_k = 1.0
		sim.IMPACTO.golpe_final(sim, b)
		if not sim.feed[0].get("fim", false):
			falha.call("último golpe não marcou a linha do feed")
		if sim.fx.time_scale() >= 1.0:
			falha.call("último golpe não ligou a câmera lenta")
		sim.fx.slow_t = 0.0
		sim.fx.slow_k = 1.0

	# projéteis de times diferentes se atravessam (não se anulam)
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	var proj_salvo: Array = sim.proj
	var obst_salvo: Array = sim.obstacles
	var walls_salvo: Array = sim.walls
	sim.obstacles = []  # sem pilares/paredes no caminho
	sim.walls = []
	sim.proj = []
	sim.gtime += sim.DT # cenário independente: nova ativação
	sim.spawn_proj(a, 0.0, 0.0, 9999.0, 10.0, 1.0)
	sim.spawn_proj(b, PI, 0.0, 9999.0, 10.0, 1.0)
	sim.proj[1]["x"] = sim.proj[0]["x"]
	sim.proj[1]["y"] = sim.proj[0]["y"]
	for p in sim.proj:
		p["hit"] = [a, b]  # não acertam lutadores neste teste
	sim.step_proj()
	if sim.proj.size() != 2:
		falha.call("projéteis inimigos colidiram entre si (sobraram %d de 2)" % sim.proj.size())

	# projétil com bloqueia_proj apaga o inimigo e continua
	testes += 1
	sim.proj = []
	sim.gtime += sim.DT # cenário independente: nova ativação
	sim.spawn_proj(a, 0.0, 0.0, 9999.0, 10.0, 1.0, {"bloqueia_proj": true})
	sim.spawn_proj(b, PI, 0.0, 9999.0, 10.0, 1.0)
	sim.proj[1]["x"] = sim.proj[0]["x"]
	sim.proj[1]["y"] = sim.proj[0]["y"]
	for p in sim.proj:
		p["hit"] = [a, b]
	sim.step_proj()
	if sim.proj.size() != 1 or not sim.proj[0]["bloqueia_proj"]:
		falha.call("bloqueia_proj não apagou o projétil inimigo (sobraram %d)" % sim.proj.size())
	# tiro inimigo em cima do lutador E da parede de vento no mesmo quadro: a parede ganha, sem dano
	testes += 1
	sim.proj = []
	sim.gtime += sim.DT # cenário independente: nova ativação
	sim.spawn_proj(a, 0.0, 0.0, 9999.0, 10.0, 1.0, {"bloqueia_proj": true})
	sim.spawn_proj(b, PI, 0.0, 9999.0, 10.0, 25.0)
	sim.proj[0]["x"] = a.x
	sim.proj[0]["y"] = a.y
	sim.proj[1]["x"] = a.x
	sim.proj[1]["y"] = a.y
	sim.proj[0]["hit"] = [a, b]
	hp0 = a.hp
	sim.step_proj()
	if a.hp != hp0 or sim.proj.size() != 1:
		falha.call("parede de vento deixou o tiro dar dano (vida %.1f -> %.1f, sobraram %d)" % [hp0, a.hp, sim.proj.size()])
	sim.proj = proj_salvo
	sim.obstacles = obst_salvo
	sim.walls = walls_salvo

	# zona de gelo (Zero Absoluto) com "dmg" tira vida por tick, deixa lento e dá Frio
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.slow = 0.0
	b.cold = 0.0
	hp0 = b.hp
	var areas_salvas: Array = sim.areas
	sim.areas = []
	sim.add_area({"o": a, "src": "r", "k": "c", "x": b.x, "y": b.y, "r": 100.0, "delay": 0.0, "dur": 1.0, "tick": 0.5,
		"zone": true, "cold": 0.5, "dmg": 20.0, "tipo_dano": "verdadeiro", "sem_escala": true, "slow": 1.0, "col": Color.WHITE})
	sim.step_areas()
	if not is_equal_approx(hp0 - b.hp, 20.0):
		falha.call("zona de gelo: tirou %.1f no tick (esperado 20)" % (hp0 - b.hp))
	if b.slow < 1.0:
		falha.call("zona de gelo: lentidão %.2f (esperado 1.0)" % b.slow)
	if b.cold <= 0.0:
		falha.call("zona de gelo não deu Frio")
	sim.areas = areas_salvas

	# números de dano: mesma fonte soma na janela curta, fontes diferentes empilham
	# em vagas separadas, crítico sai no próprio número e a fonte tem teto
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	var numeros_dano = sim.settings.get("numeros_dano", true)
	sim.settings["numeros_dano"] = true
	sim.txt = []
	sim.gtime = 500.0
	sim.dmg(b, 60.0, a, {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true})
	sim.gtime += 0.2
	sim.dmg(b, 70.0, a, {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true})
	if sim.txt.size() != 1 or str(sim.txt[0]["s"]) != "130":
		falha.call("números: mesma fonte não somou (ficou %s)" % str(sim.txt.map(func(tx): return tx["s"])))
	sim.dmg(b, 180.0, a, {"src": "q", "tipo_dano": "verdadeiro", "sem_escala": true})
	var outro = sim.make_fighter("war", sim.CENTER.x - 60.0, false)
	outro.team = 0
	outro.mods = {}
	sim.P.append(outro)
	sim.dmg(b, 80.0, outro, {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true})
	if sim.txt.size() != 3:
		falha.call("números: fontes diferentes não empilharam (ficou %d)" % sim.txt.size())
	else:
		var vagas := {}
		for tx in sim.txt:
			vagas[int(tx["slot"])] = Vector2(float(tx["ox"]), float(tx["oy"]))
		if vagas.size() != 3:
			falha.call("números: vagas repetidas %s" % str(vagas.keys()))
		var pts := vagas.values()
		for i in range(pts.size()):
			for j in range(i + 1, pts.size()):
				if absf(pts[i].x - pts[j].x) < 50.0 and absf(pts[i].y - pts[j].y) < 34.0:
					falha.call("números: vagas sobrepostas %s e %s" % [str(pts[i]), str(pts[j])])
		if int(sim.txt[1]["sz"]) > 24 or not str(sim.txt[1]["s"]).ends_with("!"):
			falha.call("números: golpe grande fora da escala (%s, fonte %d)" % [str(sim.txt[1]["s"]), int(sim.txt[1]["sz"])])
	# fora da janela, a mesma fonte vira número novo (os velhos já expiraram)
	for tx in sim.txt:
		tx["t"] = float(tx["t"]) - 1.0
	sim.txt = sim.txt.filter(func(tx): return float(tx["t"]) > 0.0)
	sim.gtime += 0.6
	sim.dmg(b, 60.0, a, {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true})
	if sim.txt.size() != 1 or str(sim.txt[0]["s"]) != "60":
		falha.call("números: fora da janela não abriu número novo (ficou %s)" % str(sim.txt.map(func(tx): return tx["s"])))
	# crítico: um número só, marcado, sem texto solto, maior que o comum e com teto
	sim.txt = []
	a.mods = {"critico": 1.0}
	var res_crit: Dictionary = sim.dmg(b, 100.0, a, {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true})
	a.mods = {}
	if not bool(res_crit.get("critico", false)) or sim.txt.size() != 1 or not bool(sim.txt[0].get("critico", false)):
		falha.call("números: crítico não veio marcado no número (ficou %s)" % str(sim.txt.map(func(tx): return tx["s"])))
	elif str(sim.txt[0]["s"]) != "180!" or int(sim.txt[0]["sz"]) < 22 or int(sim.txt[0]["sz"]) > 28:
		falha.call("números: crítico fora da escala (%s, fonte %d)" % [str(sim.txt[0]["s"]), int(sim.txt[0]["sz"])])
	# grade cheia: no máximo 6 números por alvo, vagas únicas, cura não soma com dano
	sim.txt = []
	for i in range(8):
		sim.ft(b, str(50 + i), Color.WHITE, 34, 0.9, {"fonte": "teste%d" % i})
	sim.ft(b, "+40", Color(0.5, 1, 0.6), 15, 0.8, {"fonte": "teste7"})
	var vagas2 := {}
	for tx in sim.txt:
		vagas2[int(tx["slot"])] = true
		if int(tx["sz"]) > 24:
			falha.call("números: fonte passou do teto (%d)" % int(tx["sz"]))
	if sim.txt.size() != 6 or vagas2.size() != 6:
		falha.call("números: grade passou de 6 ou repetiu vaga (%d números, %d vagas)" % [sim.txt.size(), vagas2.size()])
	sim.settings["numeros_dano"] = numeros_dano
	sim.txt = []

	# cura ao eliminar: 15% da vida máxima de quem levou o abate (geral.cura_ao_eliminar_pct)
	testes += 1
	if not is_equal_approx(sim.gv("cura_ao_eliminar_pct", -1.0), 0.15):
		falha.call("cura ao eliminar: balance.json deveria trazer 0.15, veio %.3f" % sim.gv("cura_ao_eliminar_pct", -1.0))
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	a.hp = 500.0
	sim.P[0].hp = 500.0   # aliado que só assiste não cura
	sim.txt = []
	b.hp = 100.0
	sim.dmg(b, 10.0, sim.P[0], {"src": "b"})
	b.hp = 10.0
	sim.dmg(b, 50.0, a, {"src": "b"})
	var esperado: float = 500.0 + a.maxhp * 0.15
	if not is_equal_approx(a.hp, esperado):
		falha.call("cura ao eliminar: autor do abate %.1f, esperado %.1f" % [a.hp, esperado])
	if not is_equal_approx(sim.P[0].hp, 500.0):
		falha.call("cura ao eliminar: assistência curou junto (%.1f)" % sim.P[0].hp)
	var achou_verde := false
	for tx in sim.txt:
		if str(tx["s"]) == "+%d" % int(a.maxhp * 0.15) and Color(tx["c"]).g > 0.9:
			achou_verde = true
	if not achou_verde:
		falha.call("cura ao eliminar: faltou número verde subindo em %s" % str(sim.txt.map(func(tx): return tx["s"])))
	# teto: cura só até a vida máxima e o número mostra o que curou de verdade
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	a.hp = a.maxhp - 10.0
	sim.txt = []
	b.hp = 10.0
	sim.dmg(b, 50.0, a, {"src": "b"})
	if not is_equal_approx(a.hp, a.maxhp):
		falha.call("cura ao eliminar passou do teto: %.1f de %.1f" % [a.hp, a.maxhp])
	if not sim.txt.any(func(tx): return str(tx["s"]) == "+10"):
		falha.call("cura ao eliminar no teto: número deveria ser +10, veio %s" % str(sim.txt.map(func(tx): return tx["s"])))
	# números de cura: forte sobe na hora, pulso pequeno soma num número só, vida cheia não mostra nada
	testes += 1
	d = _dupla(sim)
	a = d[0]
	a.mods = {}
	var opcao_numeros = sim.settings.get("numeros_dano", true)
	sim.settings["numeros_dano"] = true
	sim.txt = []
	sim.cura_soma.clear()
	a.hp = a.maxhp
	sim.curar(a, 100.0)
	if not sim.txt.is_empty() or not sim.cura_soma.is_empty():
		falha.call("números de cura: vida cheia mostrou cura")
	a.hp = a.maxhp * 0.5
	sim.curar(a, a.maxhp * 0.10)
	if sim.txt.size() != 1 or str(sim.txt[0]["s"]) != "+%d" % int(a.maxhp * 0.10 + 0.01):
		falha.call("números de cura: cura forte não subiu na hora (ficou %s)" % str(sim.txt.map(func(tx): return tx["s"])))
	sim.txt = []
	var vida_pulsos: float = a.hp
	var subiram := 0
	var somado := 0
	for i in range(60):   # dois segundos de 5% da vida por segundo, como na base das runas
		sim.gtime += sim.DT
		sim.curar(a, a.maxhp * 0.05 * sim.DT)
		sim.IMPACTO.passo_cura(sim, sim.DT)
		for tx in sim.txt:
			subiram += 1
			somado += int(str(tx["s"]))
		sim.txt = []
	for i in range(30):   # a cura parou: o resto da soma sobe
		sim.IMPACTO.passo_cura(sim, sim.DT)
	for tx in sim.txt:
		subiram += 1
		somado += int(str(tx["s"]))
	if subiram < 2 or subiram > 3:
		falha.call("números de cura: 2 s de cura aos poucos deram %d números (esperado 2 ou 3)" % subiram)
	if absf(float(somado) - (a.hp - vida_pulsos)) > 3.0:
		falha.call("números de cura: os números somam %d e a vida subiu %.1f" % [somado, a.hp - vida_pulsos])
	if not sim.cura_soma.is_empty():
		falha.call("números de cura: sobrou soma depois que a cura parou")
	# opção desligada esconde a cura junto com o dano
	sim.txt = []
	sim.settings["numeros_dano"] = false
	a.hp = a.maxhp * 0.5
	sim.curar(a, a.maxhp * 0.10)
	if not sim.txt.is_empty():
		falha.call("números de cura: apareceram com a opção desligada")
	sim.settings["numeros_dano"] = opcao_numeros
	sim.txt = []
	# morte sem atacante (zona, sem ninguém ter batido): ninguém cura
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	a.hp = 500.0
	b.hp = 10.0
	sim.dmg(b, 50.0, null, {"src": "zona"})
	if not is_equal_approx(a.hp, 500.0) or a.kills != 0:
		falha.call("morte sem atacante curou ou deu abate (vida %.1f, abates %d)" % [a.hp, a.kills])
	# autor do abate já caído não cura de volta
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	a.hp = 0.0
	b.hp = 10.0
	sim.dmg(b, 50.0, a, {"src": "b"})
	if a.hp != 0.0:
		falha.call("cura ao eliminar ressuscitou o autor caído (vida %.1f)" % a.hp)
	# valor vem do JSON: mudar geral.cura_ao_eliminar_pct muda a cura
	testes += 1
	var pct_antigo: float = sim.BAL["geral"]["cura_ao_eliminar_pct"]
	sim.BAL["geral"]["cura_ao_eliminar_pct"] = 0.5
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	a.hp = 100.0
	b.hp = 10.0
	sim.dmg(b, 50.0, a, {"src": "b"})
	if not is_equal_approx(a.hp, 100.0 + a.maxhp * 0.5):
		falha.call("cura ao eliminar ignorou o JSON: vida %.1f, esperado %.1f" % [a.hp, 100.0 + a.maxhp * 0.5])
	sim.BAL["geral"]["cura_ao_eliminar_pct"] = pct_antigo
	sim.txt = []

	# restaura o estado global
	for k in GUARDAR:
		sim.set(k, salvo[k])
	sim.adm["god"] = adm_god
	sim.sfx.bias = 0.0
	print("   combate: %d testes, ok = %s" % [testes, str(problemas.is_empty())])
	return problemas


# dois guerreiros novos, perto, de times diferentes, olhando um para o outro; P[0] é um terceiro longe
static func _dupla(sim) -> Array:
	var x0: float = sim.CENTER.x
	var a = sim.make_fighter("war", x0 - 20.0, false)
	var b = sim.make_fighter("war", x0 + 20.0, true)
	var obs = sim.make_fighter("war", x0 - 2000.0, false)
	a.team = 0
	b.team = 1
	obs.team = 0
	for m in [a, b]:
		m.inv = 0.0
		m.imm = 0.0
		m.armor = 0.0
		m.blk = false
		m.blk_t = 0.0
		m.mods = {}
	sim.P = [obs, a, b]
	sim.feed = []
	sim.team_kills = [0, 0]
	return [a, b]
