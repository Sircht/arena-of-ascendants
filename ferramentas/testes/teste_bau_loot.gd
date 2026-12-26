extends RefCounted
# Testes do que vem no baú (data/bau_loot.json, nucleo/bau_loot.gd): tabela certa, chances respeitadas,
# qualidade por rodada, carta que não serve dá lugar a outra, e o convidado da sala recebe o baú.

const LOOT := preload("res://nucleo/bau_loot.gd")
const CARTAS := preload("res://nucleo/cartas.gd")
const GUARDAR := ["P", "mode", "rodada", "bau", "bau_fim", "bau_sorteado", "rodada_t", "evento", "BAU_LOOT", "mstats", "pontos_time", "boletim"]
const VEZES := 1500


static func rodar(sim) -> Array:
	seed(2612)
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Baú, conteúdo: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate(true) if v is Dictionary and k != "bau" else v
	sim.mode = "ffa"
	sim.evento = {}
	sim.mstats = {}
	var a = sim.make_fighter("war", sim.CENTER.x, false)
	var b = sim.make_fighter("arc", sim.CENTER.x + 900.0, true)
	b.team = 1
	sim.P = [b, a]

	for e in LOOT.conferir(sim):
		falha.call(e)
	for q in LOOT.RARIDADES:
		if not sim.BAU_LOOT.has(q):
			falha.call("falta a qualidade " + q)

	# as raridades que saem batem com a tabela de cada qualidade
	sim.rodada = 3
	for q in sim.BAU_LOOT:
		var conta := {}
		for i in range(VEZES):
			a.cards = []
			a.mods = {}
			var saiu: Array = LOOT.abrir(sim, a, q)
			if saiu.size() != int(sim.BAU_LOOT[q]["cartas"]) or a.cards.size() != saiu.size():
				falha.call("%s entregou %d carta(s)" % [q, saiu.size()])
				break
			var r := str(saiu[0]["raridade"])
			conta[r] = int(conta.get(r, 0)) + 1
		for it in sim.BAU_LOOT[q]["itens"]:
			if it.has("carta"):
				continue
			var veio := 100.0 * float(conta.get(it["raridade"], 0)) / VEZES
			if absf(veio - float(it["chance"])) > 6.0:
				falha.call("%s deu %.1f%% de %s, a tabela diz %.1f%%" % [q, veio, it["raridade"], it["chance"]])

	# qualidade: a maldita respeita a rodada, e a lendária cresce com elas
	var vistas := {}
	for rod in [1, 6]:
		sim.rodada = rod
		vistas[rod] = {}
		for i in range(VEZES):
			var q := LOOT.sortear_qualidade(sim)
			vistas[rod][q] = int(vistas[rod].get(q, 0)) + 1
	if vistas[1].has("maldita"):
		falha.call("baú maldito caiu na rodada 1")
	if int(vistas[6].get("lendaria", 0)) <= int(vistas[1].get("lendaria", 0)):
		falha.call("baú lendário não ficou mais comum nas rodadas finais")

	# carta certa: sai quando serve; quando não serve, outro item da tabela entra no lugar
	var de_outro := {}
	for c in sim.CARDS:
		if c.has("herois") and not c["herois"].has("war"):
			de_outro = c
			break
	sim.BAU_LOOT = {"teste": {"peso": 1, "cartas": 1, "itens": [{"carta": "ima_de_ouro", "chance": 100}]},
		"troca": {"peso": 1, "cartas": 1, "itens": [{"carta": str(de_outro.get("id", "")), "chance": 99.9}, {"raridade": "comum", "chance": 0.1}]}}
	a.cards = []
	a.mods = {}
	var certa: Array = LOOT.abrir(sim, a, "teste")
	if certa.is_empty() or str(certa[0]["id"]) != "ima_de_ouro":
		falha.call("item de carta certa não entregou a carta")
	a.cards = []
	a.mods = {}
	var troca: Array = LOOT.abrir(sim, a, "troca")
	if troca.is_empty() or str(troca[0]["raridade"]) != "comum":
		falha.call("carta de outro herói não deu lugar ao próximo item")

	# pela regra: o baú cai com qualidade, abre e avisa a raridade do que saiu
	sim.BAU_LOOT = salvo["BAU_LOOT"]
	sim.evento = {"bau": true}
	sim.bau = {}
	sim.bau_sorteado = false
	sim.rodada_t = 60.0
	CARTAS.bau_passo(sim, 0.016)
	if not LOOT.RARIDADES.has(sim.bau.get("qual", "")):
		falha.call("baú caiu sem qualidade")
	a.cards = []
	a.mods = {}
	a.x = float(sim.bau.get("x", 0.0))
	a.y = float(sim.bau.get("y", 0.0))
	b.x = a.x + 900.0
	sim.bau["cai"] = 1.0
	var n := int(sim.bau_fim.get("n", 0))
	for i in range(40):
		if sim.bau.is_empty():
			break
		CARTAS.bau_passo(sim, 0.1)
		sim.evento = {}
	if a.cards.size() != 1:
		falha.call("abrir pela regra deu %d carta(s)" % a.cards.size())
	elif int(sim.bau_fim.get("n", 0)) != n + 1 or str(sim.bau_fim.get("rar", "")) != str(sim.card_by_id(a.cards[0])["raridade"]):
		falha.call("a raridade avisada ao desenho não é a da carta: %s" % sim.bau_fim)

	# a zona anda para o lugar sorteado: o baú tem de cair dentro dela
	var destino: Vector2 = sim.zone_manager.destino_m
	var tempo: float = sim.zone_manager.tempo
	var zona_k: float = sim.zone_k
	sim.zone_manager.destino_m = Vector2(25, 0)
	sim.zone_manager.tempo = 75.0
	sim.zone_k = sim.zone_manager.fracao_atual()
	for i in range(60):
		var p: Vector2 = CARTAS._lugar_do_bau(sim)
		if p.distance_to(sim.zone_manager.centro_px) > maxf(sim.RAD.x, sim.RAD.y) * sim.zone_k:
			falha.call("baú caiu fora da zona que andou")
			break
	sim.zone_manager.destino_m = destino
	sim.zone_manager.tempo = tempo
	sim.zone_k = zona_k

	for k in GUARDAR:
		sim.set(k, salvo[k])
	return problemas
