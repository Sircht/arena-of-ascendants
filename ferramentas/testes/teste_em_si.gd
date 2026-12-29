extends RefCounted
# ALT + skill: a skill mirada no chão sai na hora em cima do próprio herói. Skill de direção (linha, cone,
# muro) não vale: abre a mira de sempre. Regra em nucleo/em_si.gd, campo "em_si" em data/balance.json.

const VAL := preload("res://rede/validacao.gd")
# herói -> skills que têm que sair nele mesmo com ALT
const NO_CHAO := {"war": ["r"], "arc": ["e", "r"], "mag": ["r"], "dk": ["e", "r"], "ves": ["r"], "aion": ["e", "r"],
	"atlas": ["q", "r"], "daiken": ["e"], "mori": ["e"], "aurelia": ["q"], "solenne": ["e"], "tekton": ["q", "r"], "sirius": ["e"]}
const DIRECAO := {"war": ["q"], "arc": ["q"], "mag": ["q", "e"], "dk": ["q"], "ves": ["q"], "aion": ["q"],
	"atlas": ["e"], "daiken": ["q"], "vorana": ["q", "r"], "gravion": ["q", "r"], "anthares": ["q", "e", "r"], "solenne": ["q", "r"]}


static func _tecla(k: String, desce: bool, alt: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = {"q": KEY_Q, "e": KEY_E, "r": KEY_R}[k]
	ev.pressed = desce
	ev.alt_pressed = alt
	return ev


# herói sozinho, com tudo pronto e a mira longe, à direita
static func _heroi(sim, cls: String):
	var m = sim.make_fighter(cls, sim.CENTER.x, false)
	m.y = sim.CENTER.y
	m.mods = {}
	m.ult = 100.0
	for k in m.cd:
		m.cd[k] = 0.0
	m.ax = m.x + 150.0
	m.ay = m.y
	var lista = sim.P.duplicate()
	lista.clear()
	lista.append(m)
	sim.P = lista
	sim.in_buf = {}
	sim.areas = []
	sim.traps = []
	sim.proj = []
	return m


# um passo do lutador com o que está guardado na fila, como no jogo
static func _passo(sim, m, fila: Dictionary) -> void:
	for k in fila:
		m.set("p" + k, true)
	sim.upd(m, sim.DT)
	for k in ["q", "e", "r"]:
		m.set("p" + k, false)


# onde a skill caiu, em px a partir de onde o herói estava (INF = não saiu)
static func _distancia(sim, m, k: String, o: Vector2) -> float:
	var p := Vector2.INF
	if m.cls == "arc" and k == "e":
		if not sim.traps.is_empty():
			p = Vector2(sim.traps[0]["x"], sim.traps[0]["y"])
	elif m.cls == "dk" and k == "e":
		if m.mark_t > 0.0:
			p = Vector2(m.mark_x, m.mark_y)
	elif m.cls == "mori":
		if float(m.chg_t.get("ml", 0.0)) > 0.0:
			p = Vector2(m.chg_t["ml_x"], m.chg_t["ml_y"])
	elif m.cls == "solenne":
		p = Vector2(m.chg_t.get("sl_x", INF), m.chg_t.get("sl_y", INF))
	elif m.cls == "tekton" and k == "r":   # a pirâmide não é área: vale o meio dela
		if not m.tekton_pir.is_empty():
			p = sim.SK["tekton"].centro(m.tekton_pir)
	elif m.cls == "ves":
		if m.invis_t > 0.0:   # a área da dança só existe como efeito: ela reaparece no ponto escolhido
			for i in int(1.3 / sim.DT):
				sim.gtime += sim.DT
				sim.step_areas()
				if m.x != o.x or m.y != o.y:
					break
			p = Vector2(m.x, m.y)
	else:
		for a in sim.areas:
			if a.get("src", "") == k:
				p = Vector2(a["x"], a["y"])
				break
	return p.distance_to(o) if p.is_finite() else INF


static func rodar(sim) -> Array:
	var pr: Array = []
	var guarda := {}
	for k in ["P", "state", "in_buf", "areas", "traps", "proj", "walls", "mode", "gtime", "pause_open", "pick_open", "card_open", "adm_edit", "adm_fantasma"]:
		guarda[k] = sim.get(k)
	sim.state = "play"
	sim.mode = "runas"
	sim.walls = []
	for k in ["pause_open", "pick_open", "card_open", "adm_fantasma"]:
		sim.set(k, false)
	sim.adm_edit = ""
	sim.CTRL.aplicar({})

	for cls in NO_CHAO:
		for k in NO_CHAO[cls]:
			var m = _heroi(sim, cls)
			var o := Vector2(m.x, m.y)
			sim.play_action(_tecla(k, true, true))
			if m.aim != "" or not sim.in_buf.has(k):
				pr.append("ALT + skill: %s %s não saiu na hora" % [cls, k])
				continue
			_passo(sim, m, sim.in_buf)
			if absf(m.ax - o.x - 150.0) > 0.1:
				pr.append("ALT + skill: %s %s mudou a mira do jogador" % [cls, k])
			var d := _distancia(sim, m, k, o)
			if d > 6.0:
				pr.append("ALT + skill: %s %s caiu a %.0f px do herói" % [cls, k, d])
			# soltar a tecla depois não pode repetir a skill
			sim.in_buf.clear()
			sim.play_action(_tecla(k, false, true))
			if sim.in_buf.has(k):
				pr.append("ALT + skill: soltar %s %s usou a skill de novo" % [cls, k])

	for cls in DIRECAO:
		for k in DIRECAO[cls]:
			var m = _heroi(sim, cls)
			sim.play_action(_tecla(k, true, true))
			if m.aim != k or sim.in_buf.has(k):
				pr.append("ALT + skill: %s %s é de direção e deveria abrir a mira normal" % [cls, k])

	# Aion na outra forma: o E vira arremesso em linha e deixa de valer
	var a = _heroi(sim, "aion")
	a.aion_forma = 1
	sim.play_action(_tecla("e", true, true))
	if a.aim != "e":
		pr.append("ALT + skill: o arremesso do Aion deveria abrir a mira normal")

	# sem ALT nada muda: segura, solta e cai na mira. Vale mesmo logo depois de um uso com ALT
	var s = _heroi(sim, "aurelia")
	sim.play_action(_tecla("q", true, true))
	sim.in_buf.clear()
	sim.play_action(_tecla("q", true, false))
	if s.aim != "q" or sim.in_buf.has("q"):
		pr.append("ALT + skill: sem ALT a mira normal deveria abrir")
	sim.play_action(_tecla("q", false, false))
	_passo(sim, s, sim.in_buf)
	if absf(_distancia(sim, s, "q", Vector2(s.x, s.y)) - 150.0) > 6.0:
		pr.append("ALT + skill: sem ALT a skill deveria cair na mira")

	# ataque segurado junto: em recarga, o pedido não pode puxar o golpe do Boreas para os pés dele
	var b = _heroi(sim, "mag")
	b.ult = 0.0
	b.fire = true
	sim.play_action(_tecla("r", true, true))
	_passo(sim, b, sim.in_buf)
	if _distancia(sim, b, "b", Vector2(b.x, b.y)) < 100.0:
		pr.append("ALT + skill: o básico caiu nos pés do herói")

	# convidado na sala: o anfitrião recebe o pedido na fila do lutador dele e decide igual
	_heroi(sim, "brom")
	var c = sim.make_fighter("aurelia", sim.CENTER.x, false)
	c.peer = 7
	c.y = sim.CENTER.y
	c.mods = {}
	c.ax = c.x + 150.0
	c.ay = c.y
	sim.P.append(c)
	sim.queue_press(c, "q", true)
	_passo(sim, c, c.buf)
	if _distancia(sim, c, "q", Vector2(c.x, c.y)) > 6.0:
		pr.append("ALT + skill: o pedido do convidado não caiu nele")

	# o que chega pela rede: tecla conhecida, com ou sem a marca do ALT; o resto é recusado
	if VAL.limpar_tecla("q") != ["q", false] or VAL.limpar_tecla("q*") != ["q", true] or VAL.limpar_tecla("s") != ["s", false]:
		pr.append("ALT + skill: tecla válida da rede foi recusada")
	for ruim in ["", "*", "s*", "x", "x*", "q**", "qq"]:
		if VAL.limpar_tecla(ruim) != []:
			pr.append("ALT + skill: tecla '%s' da rede deveria ser recusada" % ruim)

	for k in guarda:
		sim.set(k, guarda[k])
	if pr.is_empty():
		print("   ALT + skill: sai no próprio herói nas skills de área, mira normal nas de direção, 0 problema(s)")
	return pr
