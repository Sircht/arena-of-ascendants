extends RefCounted
# Rastro de Pólvora, Titã, Troca de Destino e Dominó: a regra e o que chega ao convidado pela rede.
# Regras em nucleo/cartas.gd, números em data/cartas.json.

const CARTAS := preload("res://nucleo/cartas.gd")
const NOVAS := ["rastro_de_polvora", "tita", "troca_de_destino", "domino"]
const GUARDAR := ["P", "mode", "gtime", "proj", "areas", "walls", "traps", "obstacles", "obstacles_tiro", "ev_mods", "crown", "rodada",
	"mstats", "feed", "team_kills", "last_hit", "streak_n", "streak_t", "state"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Cartas absurdas: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v
	sim.mode = "ffa"
	sim.ev_mods = {}
	sim.crown = null
	sim.rodada = 3
	sim.team_kills = [0, 0, 0, 0]

	# Brom é zona protegida: nenhuma das quatro aparece para ele
	for id in NOVAS:
		var c: Dictionary = sim.card_by_id(id)
		if c.is_empty() or not c.has("herois") or "brom" in c["herois"] or not c.get("unica", false):
			falha.call("%s precisa existir, ser única e deixar o Brom de fora" % id)

	# PÓLVORA: o dash deixa a carga na saída; explode depois, acerta inimigo e poupa o dono
	for cls in sim.card_by_id("rastro_de_polvora")["herois"]:
		var l := _lutadores(sim, [cls, "war"])
		sim.apply_card(l[0], sim.card_by_id("rastro_de_polvora"))
		var saida := Vector2(l[0].x, l[0].y)
		l[1].x = saida.x + 40.0
		l[0].ax = saida.x - 200.0
		l[0].mx = -1.0
		sim.do_shift(l[0])
		var cargas: Array = sim.areas.filter(func(a): return str(a.get("efx", "")) == "cartas/polvora")
		if cargas.size() != 1 or Vector2(cargas[0]["x"], cargas[0]["y"]).distance_to(saida) > 1.0:
			falha.call("%s: o dash não deixou uma carga no ponto de saída (%d)" % [cls, cargas.size()])
			continue
		if sim.net.enc(sim.areas, {}).filter(func(a): return str(a.get("efx", "")) == "cartas/polvora").size() != 1:
			falha.call("%s: a carga não chega ao convidado" % cls)
		sim.areas = cargas
		var antes := [l[0].hp, l[1].hp]
		_areas(sim, 0.4)
		if l[1].hp < antes[1]:
			falha.call("%s: a carga explodiu antes da hora" % cls)
		_areas(sim, 0.5)
		if l[1].hp >= antes[1] or l[0].hp < antes[0]:
			falha.call("%s: explosão devia ferir o inimigo e poupar o dono" % cls)
	# sem a carta, nada fica no chão
	var s := _lutadores(sim, ["war", "war"])
	sim.do_shift(s[0])
	if not sim.areas.filter(func(a): return str(a.get("efx", "")) == "cartas/polvora").is_empty():
		falha.call("dash sem a carta deixou pólvora")

	# TITÃ: corpo maior para levar golpe, mais alcance de perto, vida só fora do Atlas
	for cls in sim.card_by_id("tita")["herois"]:
		var l := _lutadores(sim, [cls, "arc"])
		var vida: float = l[0].maxhp
		sim.apply_card(l[0], sim.card_by_id("tita"))
		var esperada := vida * (1.0 if cls == "atlas" else 1.2)
		if not is_equal_approx(l[0].maxhp, esperada):
			falha.call("%s Titã com vida %.0f (esperado %.0f)" % [cls, l[0].maxhp, esperada])
		if not is_equal_approx(sim.corpo(l[0]), 14.0 * 1.35) or not is_equal_approx(sim.corpo(l[1]), 14.0):
			falha.call("%s: tamanho do corpo errado" % cls)
		# o convidado calcula o tamanho por m.mods: tem que ir no estado
		if not "mods" in sim.net.fields():
			falha.call("mods fora do estado da rede: convidado não veria o Titã grande")
		# golpe básico alcança mais longe só com a carta
		var acertou: Array = []
		for com in [false, true]:
			var k := _lutadores(sim, [cls, "arc"])
			if com:
				sim.apply_card(k[0], sim.card_by_id("tita"))
			var B: Dictionary = sim.sk(k[0], "b")
			k[1].x = k[0].x + float(B["raio"]) * 1.12 + 14.0
			k[0].f = 0.0
			k[0].ax = k[1].x
			var hp0: float = k[1].hp
			sim.SK[cls].basico(sim, k[0]) if cls != "war" else sim.SK[cls].basic_combo(sim, k[0])
			_areas(sim, 0.5)
			acertou.append(k[1].hp < hp0)
		if acertou != [false, true]:
			falha.call("%s: alcance do básico sem/com Titã = %s" % [cls, str(acertou)])
	# tiro que passaria raspando acerta o gigante
	var raspou: Array = []
	for com in [false, true]:
		var l := _lutadores(sim, ["war", "arc"])
		if com:
			sim.apply_card(l[0], sim.card_by_id("tita"))
		var hp0: float = l[0].hp
		sim.spawn_proj(l[1], PI, 600.0, 400.0, 4.0, 50.0, {"origem_x": l[0].x + 60.0, "origem_y": l[0].y + 20.0, "src": "b"})
		for i in range(20):
			sim.step_proj()
		raspou.append(l[0].hp < hp0)
	if raspou != [false, true]:
		falha.call("tiro de raspão sem/com Titã = %s" % str(raspou))

	# TROCA: o Q troca os dois de lugar uma vez; o básico não; armadura segura
	for caso in [["arc", "q", 0.0, true], ["mag", "q", 0.0, true], ["arc", "b", 0.0, false], ["arc", "q", 1.0, false]]:
		var l := _lutadores(sim, [caso[0], "war", "war"])
		sim.apply_card(l[0], sim.card_by_id("troca_de_destino"))
		l[1].armor = caso[2]
		l[1].x = l[0].x + 120.0
		l[2].x = l[0].x + 190.0
		var a := Vector2(l[0].x, l[0].y)
		var b := Vector2(l[1].x, l[1].y)
		var c2 := Vector2(l[2].x, l[2].y)
		sim.fx.rec = []
		sim.spawn_proj(l[0], 0.0, 700.0, 300.0, 7.0, 40.0, {"origem_x": a.x + 20.0, "origem_y": a.y, "src": caso[1], "pierce": 3})
		for i in range(40):
			sim.step_proj()
		var trocou: bool = Vector2(l[0].x, l[0].y).distance_to(b) < 1.0 and Vector2(l[1].x, l[1].y).distance_to(a) < 1.0
		if trocou != caso[3]:
			falha.call("troca %s: trocou = %s" % [str(caso), str(trocou)])
		if caso[2] == 0.0 and Vector2(l[2].x, l[2].y).distance_to(c2) > 1.0:
			falha.call("troca %s: mexeu no segundo inimigo" % str(caso))
		if caso[3] and sim.fx.rec.filter(func(e): return e[0] == "skill" and str(e[1][0]) == "cartas/troca").size() != 2:
			falha.call("troca %s: o efeito não foi gravado para a rede" % str(caso))
		sim.fx.rec = null

	# DOMINÓ: um abate derruba a fila em sequência, com dano menor a cada elo, e tem fim
	var f := _lutadores(sim, ["daiken", "arc", "arc", "arc"])
	sim.apply_card(f[0], sim.card_by_id("domino"))
	f[0].x -= 400.0
	for i in range(1, 4):
		f[i].x = sim.CENTER.x + i * 90.0
		f[i].hp = 20.0
	var dono_hp: float = f[0].hp
	sim.dmg(f[1], 500.0, f[0], {"src": "b"})
	var primeira: float = float(sim.areas[0]["dmg"]) if not sim.areas.is_empty() else 0.0
	if f[2].hp <= 0.0:
		falha.call("Dominó sem intervalo: o segundo caiu na hora")
	_areas(sim, 0.45)
	if f[2].hp > 0.0 or f[3].hp <= 0.0:
		falha.call("Dominó: esperado só o segundo caído, vidas %.0f e %.0f" % [f[2].hp, f[3].hp])
	var segunda: float = float(sim.areas[-1]["dmg"]) if not sim.areas.is_empty() else 0.0
	_areas(sim, 0.6)
	if f[3].hp > 0.0 or f[0].kills != 3 or f[0].hp < dono_hp:
		falha.call("Dominó: a corrente não fechou (terceiro %.0f, abates %d)" % [f[3].hp, f[0].kills])
	if primeira <= 0.0 or not is_equal_approx(segunda, primeira * sim.ccfg("domino_queda", 0.0)):
		falha.call("Dominó: dano do elo %.0f depois de %.0f" % [segunda, primeira])
	_areas(sim, 1.0)
	if not sim.areas.is_empty():
		falha.call("Dominó: sobrou explosão depois da corrente")

	for k in GUARDAR:
		sim.set(k, salvo[k])
	if problemas.is_empty():
		print("   cartas absurdas: polvora, tita, troca e domino ok")
	return problemas


static func _lutadores(sim, classes: Array) -> Array:
	var l: Array = []
	for i in range(classes.size()):
		var m = sim.make_fighter(classes[i], sim.CENTER.x + i * 100.0, i > 0)
		m.team = i
		m.y = sim.CENTER.y
		m.inv = 0.0
		m.mods = {}
		m.cards = []
		l.append(m)
	sim.P = l
	sim.proj = []
	sim.areas = []
	sim.walls = []
	sim.traps = []
	sim.obstacles = []
	sim.obstacles_tiro = []
	sim.gtime += 1.0
	return l


static func _areas(sim, seg: float) -> void:
	for i in range(int(seg / sim.DT)):
		sim.gtime += sim.DT
		sim.step_areas()
