extends SceneTree
# Simula a Ascensão normal só com bots para escolher a quantidade fixa do hub.
# Uso: godot --headless --path . -s res://ferramentas/simular_ascensao_bots.gd -- --partidas 8
# Compara solo 4, 6, 8, 10 e duplas 4, 6, 8 jogadores no total.
# Mede duração da partida, rounds, duração do round, primeira eliminação,
# tempo em contato com inimigo perto e rounds que batem no limite de 90 s.
# Sala criada não entra aqui: lá quantidade e formato continuam livres.
# Mapa de 105 x 105 m e spawns reais de data/mapas3d/arena_definitiva.json.

const STEP := 1.0 / 30.0
const CONTATO_M := 14.0
const PX_POR_M := 24.0
var sim
var args := {"partidas": "8", "dificuldade": "1", "semente": "1512"}
var started := false


func _initialize() -> void:
	var ua := OS.get_cmdline_user_args()
	var i := 0
	while i < ua.size():
		if str(ua[i]).begins_with("--") and i + 1 < ua.size():
			args[str(ua[i]).substr(2)] = ua[i + 1]
			i += 1
		i += 1
	seed(int(args["semente"]))
	sim = load("res://main.gd").new()
	sim.headless = true
	sim.auto_play = true
	sim.acc_name = "Bot"
	root.add_child(sim)


func _process(_dt: float) -> bool:
	if started:
		return true
	started = true
	sim.set_process(false)
	rodar()
	return true


func media(v: Array) -> float:
	if v.is_empty():
		return 0.0
	var soma := 0.0
	for x in v:
		soma += float(x)
	return soma / v.size()


func preparar_mapa() -> void:
	# mapa de verdade: tamanho, paredes, moitas e nascimentos saem do layout atual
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


func rodar() -> void:
	var partidas := maxi(1, int(args["partidas"]))
	print("ASCENSAO BOTS, simulacao com bots reais, %d partidas por formato, dificuldade %s" % [partidas, args["dificuldade"]])
	print("formato jogadores lados partida_min rounds round_s primeira_elim_s contato_% timeout_%")
	for cfg in [[false, 4], [false, 6], [false, 8], [false, 10], [true, 4], [true, 6], [true, 8]]:
		var duplas: bool = cfg[0]
		var total: int = cfg[1]
		var duracoes: Array = []
		var rounds: Array = []
		var round_s: Array = []
		var primeiras: Array = []
		var contatos: Array = []
		var timeouts := 0
		var rounds_total := 0
		for p in range(partidas):
			sim.diff = clampi(int(args["dificuldade"]), 0, 2)
			sim.mode = "ffa"
			sim.match_vs = "bots"
			sim.ffa_duplas = duplas
			sim.ffa_n = total
			sim.my_cls = sim.ORDER[(p + total) % sim.ORDER.size()]
			sim.foe_cls = []
			sim.auto_play = true
			preparar_mapa()
			sim.begin()
			if sim.state != "play" or sim.P.is_empty():
				sim.start_round()   # pula a tela de versus, que não existe sem janela
			sim.P[0].bot = true
			if sim.card_open:
				sim.card_open = false
			var t := 0.0
			var contato := 0.0
			var vivos_antes: int = sim.P.size()
			var primeira := -1.0
			var rodada_antes: int = sim.rodada
			for passo in range(int(900.0 / STEP)):
				var fim_antes: float = sim.round_end_t
				sim.tick(STEP)
				t += STEP
				if sim.card_open:
					sim.choose_card(randi() % sim.card_opts.size())
					sim.card_open = false
				var vivos := 0
				var perto := false
				for a in sim.P:
					if a.hp <= 0.0:
						continue
					vivos += 1
					for b in sim.P:
						if b.hp <= 0.0 or b.team == a.team:
							continue
						if Vector2(a.x - b.x, a.y - b.y).length() <= CONTATO_M * PX_POR_M:
							perto = true
							break
					if perto:
						break
				if perto:
					contato += STEP
				if primeira < 0.0 and vivos < vivos_antes and sim.rodada_t > 0.0:
					primeira = sim.rodada_t
					primeiras.append(primeira)
				vivos_antes = vivos
				if fim_antes < 0.0 and sim.round_end_t >= 0.0:
					round_s.append(sim.rodada_t)
					rounds_total += 1
					if sim.rodada_t >= 89.0:
						timeouts += 1
					primeira = -1.0
					vivos_antes = sim.P.size()
				if sim.rodada != rodada_antes:
					rodada_antes = sim.rodada
					primeira = -1.0
					vivos_antes = sim.P.size()
				if sim.state != "play":
					break
			duracoes.append(t / 60.0)
			rounds.append(sim.rodada)
			contatos.append(100.0 * contato / maxf(1.0, t))
		print("%s %d %d %.2f %.2f %.1f %.1f %.1f %.1f" % [
			"duplas" if duplas else "solo", total, total / 2 if duplas else total,
			media(duracoes), media(rounds), media(round_s), media(primeiras),
			media(contatos), 100.0 * timeouts / maxi(1, rounds_total)])
	quit(0)
