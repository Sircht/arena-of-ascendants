extends RefCounted
# Testes do Aion HUD + melee agressivo: tecla C visível no HUD com ícone da
# forma atual (círculos do Tecelão, espada do Ponteiro, arte modular em
# data/icones_hud.json), recarga de 6 s da troca, tooltip dos dois kits e o
# kit do Ponteiro (combo com avanço e dano crescente, Q dash cortando
# atravessando, E bolha ofensiva com dano por tick, R ponteiros como lanças).
# Bot Ponteiro joga agressivo perseguindo alvo próximo.
# Devolve a lista de problemas (vazia = tudo certo).

const STEP := 1.0 / 30.0
const UI := preload("res://interface/ui.gd")


static func _passo(sim, segundos: float) -> void:
	for i in range(int(segundos / STEP)):
		sim.gtime += STEP
		for m in sim.P:
			if m.hp > 0.0:
				sim.upd(m, STEP)
			m.pq = false
			m.pe = false
			m.pr = false
			m.ps = false
			m.pf = false
		sim.step_areas()
		sim.step_proj()


static func _lutador(sim, cls: String, team: int, x: float, y: float):
	var m = sim.make_team_fighter(cls, team, 0)
	m.x = x
	m.y = y
	m.ax = x + 200.0
	m.ay = y
	m.f = 0.0
	m.mx = 0.0
	m.my = 0.0
	m.peer = 99
	return m


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Aion HUD/melee: " + s)
	var estado_antes: String = sim.state
	var mode_antes: String = sim.mode
	sim.mode = "1x1"
	sim.state = "play"
	sim.DT = STEP
	sim.areas.clear()
	sim.proj.clear()
	sim.walls.clear()

	# ---- HUD da tecla C: ícone da forma, moldura dourada, arte modular
	if UI.KEYS.size() < 7 or UI.KEYS[6] != "C":
		falha.call("tecla C fora do HUD (interface/ui.gd KEYS)")
	if UI.simbolo_skill("aion", 6, 0) != "circulos_tecelao":
		falha.call("ícone da forma Tecelão não é os círculos (%s)" % UI.simbolo_skill("aion", 6, 0))
	if UI.simbolo_skill("aion", 6, 1) != "espada_ponteiro":
		falha.call("ícone da forma Ponteiro não é a espada (%s)" % UI.simbolo_skill("aion", 6, 1))
	var forma_cfg: Dictionary = UI.heroi_icones("aion").get("forma", {})
	for chave in ["tecelao", "ponteiro"]:
		if not forma_cfg.get(chave, {}).has("arte"):
			falha.call("data/icones_hud.json sem campo arte modular da forma %s" % chave)
	var moldura: Color = Color.html(str(forma_cfg.get("moldura", "#000000")))
	if moldura.r < 0.8 or moldura.g < 0.55 or moldura.b > 0.45:
		falha.call("moldura da tecla C não é dourada (%s)" % str(forma_cfg.get("moldura", "")))
	# arte vazia = símbolo vetor de reserva, sem quebrar
	if UI.arte_forma_aion(sim, 0) != null and str(forma_cfg.get("tecelao", {}).get("arte", "")) == "":
		falha.call("arte vazia da forma devia cair no símbolo vetor")

	var c: Vector2 = sim.CENTER
	var aion = _lutador(sim, "aion", 0, c.x, c.y)
	var foe = _lutador(sim, "war", 1, c.x + 70.0, c.y)
	var foe2 = _lutador(sim, "brom", 1, c.x + 300.0, c.y)
	foe.bot = false
	foe2.bot = false
	sim.P = [aion, foe, foe2]
	aion.set_meta("aion_alvo", null)
	aion.set_meta("aion_proxima_marca", sim.gtime + 999.0)

	# ---- tooltip da tecla C explica os dois kits e a recarga de 6 s
	var F: Dictionary = sim.sk(aion, "f")
	if absf(float(F.get("recarga", 0.0)) - 6.0) > 0.01:
		falha.call("recarga da troca de forma não é 6 s (%s)" % str(F.get("recarga")))
	var desc_c := str(F.get("desc", ""))
	if not ("Tecelão" in desc_c and "Ponteiro" in desc_c):
		falha.call("tooltip da tecla C não explica os dois kits")
	var rows_c := UI.skill_rows(sim, "aion", 6, aion)
	if not rows_c.any(func(r): return r[0] == "RECARGA" and "6" in str(r[1])):
		falha.call("tooltip da tecla C sem recarga de 6 s (%s)" % str(rows_c))

	# ---- tooltip do Ponteiro igual ao aplicado (combo, Q, E, R)
	aion.aion_forma = 1
	# 75 do golpe + 20% da força + 30% da magia = 116
	var rows_b := UI.skill_rows(sim, "aion", 0, aion)
	if not rows_b.any(func(r): return r[0] == "DANO" and str(r[1]).begins_with("116 ") and "acerto seguido" in str(r[1])):
		falha.call("tooltip do combo sem dano base e bônus crescente (%s)" % str(rows_b))
	var rows_q := UI.skill_rows(sim, "aion", 1, aion)
	if not rows_q.any(func(r): return r[0] == "RECARGA" and "5" in str(r[1])):
		falha.call("tooltip do Q Ponteiro sem recarga de 5 s (%s)" % str(rows_q))
	var rows_e := UI.skill_rows(sim, "aion", 2, aion)
	if not rows_e.any(func(r): return r[0] == "DANO" and "12" in str(r[1])):
		falha.call("tooltip da bolha ofensiva sem dano por tick (%s)" % str(rows_e))
	var rows_r := UI.skill_rows(sim, "aion", 3, aion)
	if not rows_r.any(func(r): return r[0] == "DANO" and "lanças" in str(r[1])):
		falha.call("tooltip do R Ponteiro sem as lanças (%s)" % str(rows_r))

	# ---- combo: golpe no lugar, sem avanço, dano crescente em acertos seguidos
	var danos: Array = []
	for golpe in range(3):
		foe.hp = foe.maxhp
		foe.slow = 0.0
		foe.x = aion.x + 40.0
		foe.y = aion.y
		foe.kx = 0.0
		foe.ky = 0.0
		aion.ax = foe.x
		aion.ay = foe.y
		aion.f = 0.0
		aion.cd["b"] = 0.0
		aion.lock = 0.0
		aion.dash = 0.0
		aion.stun = 0.0
		aion.frz = 0.0
		var x_antes: float = aion.x
		aion.fire = true
		_passo(sim, 0.25)
		aion.fire = false
		if absf(aion.x - x_antes) > 2.0:
			falha.call("golpe %d do combo avançou (%.0f para %.0f), básico é no lugar" % [golpe + 1, x_antes, aion.x])
		danos.append(foe.maxhp - foe.hp)
	if danos[0] <= 0.0:
		falha.call("primeiro golpe do combo não acertou no lugar")
	elif not (danos[1] > danos[0] and danos[2] > danos[1]):
		falha.call("dano do combo não cresce em acertos seguidos (%s)" % str(danos))
	# errar zera o bônus do combo
	foe.x = aion.x + 300.0
	foe.y = aion.y
	aion.ax = foe.x
	aion.f = 0.0
	aion.cd["b"] = 0.0
	aion.lock = 0.0
	aion.dash = 0.0
	aion.stun = 0.0
	aion.frz = 0.0
	aion.fire = true
	_passo(sim, 0.25)
	aion.fire = false
	if int(aion.get_meta("aion_combo_ponteiro")) != 0:
		falha.call("errar o golpe não zerou o bônus do combo")

	# ---- Q dash cortando atravessando: acerta os dois no caminho, sem invulnerável
	aion.x = c.x
	aion.y = c.y
	foe.hp = foe.maxhp
	foe.x = c.x + 70.0
	foe.y = c.y
	foe2.hp = foe2.maxhp
	foe2.x = c.x + 130.0
	foe2.y = c.y
	aion.ax = c.x + 300.0
	aion.ay = c.y
	aion.f = 0.0
	aion.lock = 0.0
	aion.dash = 0.0
	aion.stun = 0.0
	aion.frz = 0.0
	aion.cd["q"] = 0.0
	aion.aion_areia = 0
	aion.pq = true
	_passo(sim, 0.45)
	if aion.x < c.x + 100.0:
		falha.call("Q do Ponteiro não avançou em dash (x %.0f)" % aion.x)
	if foe.hp >= foe.maxhp or foe2.hp >= foe2.maxhp:
		falha.call("Q dash não cortou os dois atravessados (hp %s e %s)" % [str(foe.hp), str(foe2.hp)])
	if aion.inv > 0.0:
		falha.call("Q dash deu invulnerável escondido")
	if float(aion.cd["q"]) < 4.0:
		falha.call("Q dash sem a recarga do Ponteiro (%.2f)" % float(aion.cd["q"]))

	# ---- E bolha ofensiva (forma Tecelao): lentifica, pausa recarga e bate por tick
	aion.aion_forma = 0
	aion.x = c.x
	aion.y = c.y
	foe.hp = foe.maxhp
	foe.slow = 0.0
	foe.x = c.x + 60.0
	foe.y = c.y
	foe.cd["q"] = 5.0
	foe2.x = c.x - 300.0
	aion.ax = foe.x
	aion.ay = foe.y
	aion.lock = 0.0
	aion.dash = 0.0
	aion.stun = 0.0
	aion.frz = 0.0
	aion.cd["e"] = 0.0
	aion.pe = true
	_passo(sim, 1.2)
	if foe.slow <= 0.0:
		falha.call("bolha ofensiva não lentificou o inimigo dentro")
	if foe.hp >= foe.maxhp:
		falha.call("bolha ofensiva não deu dano por tick")
	if float(foe.cd["q"]) < 4.5:
		falha.call("bolha ofensiva não pausou a recarga do inimigo (%.2f)" % float(foe.cd["q"]))
	sim.areas.clear()

	aion.aion_forma = 1
	# ---- R ponteiros como lanças
	aion.x = c.x
	aion.y = c.y
	foe.hp = foe.maxhp
	foe.slow = 0.0
	foe.x = c.x + 100.0
	foe.y = c.y
	aion.ax = foe.x
	aion.ay = foe.y
	aion.ult = 100.0
	aion.cd["r"] = 0.0
	aion.lock = 0.0
	aion.dash = 0.0
	aion.stun = 0.0
	aion.frz = 0.0
	aion.pr = true
	_passo(sim, 0.8)
	if not sim.areas.any(func(a): return a.get("aion_lanca", false)):
		falha.call("R do Ponteiro não chamou ponteiros como lanças")
	_passo(sim, 1.2)
	if foe.hp >= foe.maxhp:
		falha.call("lanças do R não acertaram o alvo na área")
	sim.areas.clear()

	# ---- recarga da troca: 6 s e não troca no meio
	aion.aion_forma = 1
	aion.cd["f"] = 0.0
	aion.lock = 0.0
	aion.dash = 0.0
	aion.stun = 0.0
	aion.frz = 0.0
	aion.cd["f"] = 0.0
	aion.pf = true
	_passo(sim, STEP * 2.0)
	if aion.aion_forma != 0:
		falha.call("tecla C não trocou de forma")
	if float(aion.cd["f"]) < 5.5 or float(aion.cd["f"]) > 6.01:
		falha.call("recarga da troca fora de 6 s (%.2f)" % float(aion.cd["f"]))
	aion.pf = true
	_passo(sim, STEP * 2.0)
	if aion.aion_forma != 0:
		falha.call("troca de forma ignorou a recarga de 6 s")

	# ---- bot Ponteiro agressivo: persegue, golpeia de longe pelo avanço e usa Q dash
	seed(7)
	var bot = _lutador(sim, "aion", 1, c.x, c.y)
	var alvo = _lutador(sim, "war", 0, c.x + 120.0, c.y)
	sim.P = [alvo, bot]
	bot.aion_forma = 1
	bot.cd["f"] = 99.0
	bot.ai_fire = 1.0
	bot.ai_tiro_t = 0.0
	sim.BOT.pensar(sim, bot, alvo, STEP)
	if bot.mx < 0.5:
		falha.call("bot Ponteiro não perseguiu o alvo próximo (mx %.2f)" % bot.mx)
	if not bot.fire:
		falha.call("bot Ponteiro não golpeou a 120 px contando com o avanço")
	var usou_q := false
	for i in range(40):
		bot.pq = false
		bot.pe = false
		bot.pr = false
		bot.pf = false
		sim.BOT.skills(sim, bot, alvo, 120.0, Vector2.RIGHT)
		if bot.pq:
			usou_q = true
	if not usou_q:
		falha.call("bot Ponteiro nunca usa o Q dash para fechar distância")

	sim.areas.clear()
	sim.proj.clear()
	sim.state = estado_antes
	sim.mode = mode_antes
	print("   aion hud/melee: ok = %s" % str(problemas.is_empty()))
	return problemas
