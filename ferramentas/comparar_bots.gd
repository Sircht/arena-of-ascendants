extends SceneTree
# Mede um perfil de bot contra outro na partida normal (todos contra todos), no mapa de verdade.
# Metade dos lutadores usa o perfil "a", metade o "b", com os mesmos heróis dos dois lados, então a força do
# herói se cancela. Acima de 50% = o perfil "a" joga melhor. Perfis: data/ia_bots.json.
# Uso: godot --headless --path . -s res://ferramentas/comparar_bots.gd -- a=dificil b=classico partidas=6 dif=2 semente=1
# herois=war,arc fixa os heróis; duplas=1 joga em duplas (cada dupla com um perfil só).

const PASSO := 1.0 / 30.0
const PX_POR_M := 24.0
var sim
var feito := false
var arg := {"a": "dificil", "b": "classico", "partidas": "6", "dif": "2", "semente": "1", "herois": "", "duplas": "0", "n": "6"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			arg[kv[0]] = kv[1]
	sim = load("res://main.gd").new()
	sim.headless = true
	sim.auto_play = true
	sim.acc_name = "Medicao"
	root.add_child(sim)


func _process(_dt: float) -> bool:
	if feito:
		return true
	feito = true
	sim.set_process(false)
	seed(int(arg["semente"]))
	rodar()
	quit(0)
	return true


func rodar() -> void:
	var lados := {arg["a"]: _zero(), arg["b"]: _zero()}
	var por_heroi := {}
	var acoes := {}
	var rounds := 0
	for p in range(int(arg["partidas"])):
		_nova_partida(p)
		var perfil_de: Array = []
		for i in range(sim.P.size()):
			var par: int = i / 2 if arg["duplas"] == "1" else i
			perfil_de.append(arg["a"] if (par + p) % 2 == 0 else arg["b"])
		var fim_antes := -1.0
		for passo in range(int(700.0 / PASSO)):
			for i in range(sim.P.size()):
				sim.P[i].ai_perfil = perfil_de[i]
			sim.tick(PASSO)
			if passo % 30 == 0:
				for m in sim.P:
					if m.hp > 0.0 and not m.ai_dec.is_empty():
						acoes[m.ai_dec["acao"]] = int(acoes.get(m.ai_dec["acao"], 0)) + 1
			if sim.card_open:
				# a carta do lutador 0 também é escolhida pelo bot
				var pega: Dictionary = sim.CARTAS.escolha_do_bot(sim, sim.P[0], sim.card_opts)
				sim.choose_card(maxi(0, sim.card_opts.find(pega)))
				sim.card_open = false
			if fim_antes < 0.0 and sim.round_end_t >= 0.0:
				rounds += 1
				for i in range(sim.P.size()):
					if sim.P[i].hp > 0.0:
						lados[perfil_de[i]]["vivo"] += 1
			fim_antes = sim.round_end_t
			if sim.state != "play":
				break
		for i in range(sim.P.size()):
			var m = sim.P[i]
			var l: Dictionary = lados[perfil_de[i]]
			l["abates"] += m.kills
			l["quedas"] += m.deaths
			l["dano"] += m.dmg_done
			l["pts"] += m.pts
			var h: Dictionary = por_heroi.get_or_add(m.cls, {arg["a"]: [0, 0], arg["b"]: [0, 0]})
			h[perfil_de[i]][0] += m.kills
			h[perfil_de[i]][1] += m.pts
	print("RESULTADO ", JSON.stringify({"rounds": rounds, "lados": lados, "herois": por_heroi, "acoes": acoes}))


func _zero() -> Dictionary:
	return {"abates": 0, "quedas": 0, "dano": 0.0, "pts": 0, "vivo": 0}


func _nova_partida(p: int) -> void:
	sim.diff = int(arg["dif"])
	sim.mode = "ffa"
	sim.match_vs = "bots"
	sim.ffa_duplas = arg["duplas"] == "1"
	sim.ffa_n = int(arg["n"])
	var escolha: Array = Array(arg["herois"].split(",", false)) if arg["herois"] != "" else sim.ORDER.duplicate()
	if arg["herois"] == "":
		escolha.shuffle()
	var lista: Array = []
	for i in range(sim.ffa_n):
		# mesmo herói dos dois perfis: no solo em pares seguidos, em duplas de quatro em quatro
		var k: int = (i / 4) * 2 + i % 2 if sim.ffa_duplas else i / 2
		lista.append(escolha[k % escolha.size()])
	sim.my_cls = lista[0]
	sim.foe_cls = lista.slice(1)
	sim.enemy_cls = lista[1]
	sim.auto_play = true
	_mapa()
	sim.begin()
	if sim.state != "play" or sim.P.is_empty():
		sim.start_round()
	sim.P[0].bot = true


func _mapa() -> void:
	var mapa = load("res://arena3d/mapa_modular.gd").new()
	sim.render3d = true
	sim.HALF3D = Vector2(mapa.larg, mapa.prof) * 0.5 * PX_POR_M
	sim.RAD = sim.HALF3D
	sim.obstacles = mapa.retangulos_obstaculo(PX_POR_M, sim.CENTER)
	sim.obstacles_tiro = mapa.retangulos_tiro(PX_POR_M, sim.CENTER)
	sim.obs_draw = mapa.moitas_obs(PX_POR_M, sim.CENTER)
	var pontos: Array = []
	for q in mapa.spawns():
		pontos.append(sim.CENTER + Vector2(float(q[0]), float(q[1])) * PX_POR_M)
	mapa.free()
	sim.spawns_mapa = pontos
