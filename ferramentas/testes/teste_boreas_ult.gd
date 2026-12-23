extends RefCounted
# Ult do Boreas (Zero Absoluto): o visual tem que valer pelo tempo todo em que a zona machuca,
# e refazer o visual não pode mudar a luta. Efeito: data/efeitos_skill/mag.json -> r.

const CENA := "res://assets/mag/efeitos/zero_absoluto.tscn"


static func rodar(sim) -> Array:
	var p: Array = []
	var falha := func(s: String): p.append("Ult do Boreas: " + s)
	var salvo := {}
	for k in ["P", "areas", "walls", "state", "mode", "DT", "fx"]:
		salvo[k] = sim.get(k)
	sim.state = "play"
	sim.mode = "1x1"
	sim.DT = 1.0 / 30.0
	sim.areas = []
	sim.walls = []
	sim.fx = sim.FX.new()
	sim.fx.skills.registro = []
	var S: Dictionary = sim.BAL["mag"]["skills"]["r"]
	var m = sim.make_team_fighter("mag", 0, 0)
	var alvo = sim.make_team_fighter("war", 1, 0)
	m.x = sim.CENTER.x
	m.y = sim.CENTER.y
	alvo.x = m.x + 80.0
	alvo.y = m.y
	sim.P = [m, alvo]
	m.ax = alvo.x
	m.ay = alvo.y
	m.ult = 100.0
	sim.SK["mag"].r_zero(sim, m)
	if sim.areas.size() != 1:
		falha.call("devia criar uma zona só, criou %d" % sim.areas.size())
	else:
		_conferir(sim, S, m, alvo, falha)
	for k in salvo:
		sim.set(k, salvo[k])
	return p


static func _conferir(sim, S: Dictionary, m, alvo, falha: Callable) -> void:
	var a: Dictionary = sim.areas[0]
	for par in [["r", "raio"], ["delay", "atraso"], ["dur", "duracao"], ["tick", "tick"], ["dmg", "dano"], ["cold", "frio"], ["slow", "lentidao"]]:
		if absf(float(a[par[0]]) - float(S[par[1]])) > 0.001:
			falha.call("%s da zona não veio do balance.json" % par[1])
	if str(a.get("efx", "")) != "mag/r":
		falha.call("a zona devia usar a receita mag/r")
		return
	var fim := float(S["atraso"]) + float(S["duracao"])
	# a cena da nevasca nasce no começo e dura até a zona acabar
	var vida := 0.0
	var ultimo_dano := 0.0
	var t := 0.0
	while t < fim + 1.0:
		t += sim.DT
		var hp: float = alvo.hp
		alvo.inv = 0.0
		sim.step_areas()
		if alvo.hp < hp:
			ultimo_dano = t
		alvo.hp = alvo.maxhp
		sim.fx.skills.passo(sim, sim.DT)
		for e in sim.fx.skills.fila_visual:
			if str(e.get("c", {}).get("cena", "")) == CENA:
				vida = t + float(e["vida"])
		sim.fx.skills.fila_visual.clear()
	if ultimo_dano < fim - float(S["tick"]) * 2.0:
		falha.call("a zona parou de dar dano cedo (%.2f s)" % ultimo_dano)
	if absf(vida - fim) > 0.1:
		falha.call("a nevasca some em %.2f s e a zona acaba em %.2f s" % [vida, fim])
	var saida := false
	for r in sim.fx.skills.registro:
		if r["fase"] == "saida":
			saida = true
			if absf(float(r["t"]) - fim) > 0.45:
				falha.call("o estouro final sai em %.2f s, a zona acaba em %.2f s" % [float(r["t"]), fim])
	if not saida:
		falha.call("falta o estouro final")
	# a cena desenha do primeiro ao último instante sem erro
	var no = load(CENA).instantiate()
	sim.add_child(no)
	no.andar(float(S["atraso"]) * 0.5, fim, float(S["atraso"]))
	if no.cristais_em_pe() > 0:
		falha.call("cristal nasceu antes de a zona ativar")
	for quando in [float(S["atraso"]) + 1.0, fim - 0.1]:
		no.andar(quando, fim, float(S["atraso"]))
		if no.cristais_em_pe() < 20:
			falha.call("em %.1f s só %d cristais em pé" % [quando, no.cristais_em_pe()])
	no.free()
