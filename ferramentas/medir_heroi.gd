extends SceneTree
# Mede um herói nos dois modos, só com bots, no mapa de verdade.
#   modo=ascensao  solo: ele e mais cinco sorteados. Imprime pontos, abates e quedas por herói, para ver onde ele cai.
#   modo=runas     5 contra 5 com os mesmos quatro companheiros dos dois lados: muda só ele contra `contra`.
# Uso: godot --headless --path . -s res://ferramentas/medir_heroi.gd -- heroi=aurelia modo=ascensao partidas=4 semente=1 [contra=mori]
# Só compara: bot não joga como gente. Para juntar processos, some as linhas LINHA.

const PASSO := 1.0 / 30.0
const PX_POR_M := 24.0
var sim
var feito := false
var arg := {"heroi": "aurelia", "modo": "ascensao", "partidas": "4", "semente": "1", "contra": "mori", "dif": "2", "n": "6"}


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
	sim.diff = int(arg["dif"])
	sim.match_vs = "bots"
	for i in int(arg["partidas"]):
		if arg["modo"] == "runas":
			_runas(i)
		else:
			_ascensao(i)
	quit(0)
	return true


func _ascensao(_i: int) -> void:
	var outros: Array = sim.ORDER.filter(func(c): return c != arg["heroi"])
	outros.shuffle()
	sim.mode = "ffa"
	sim.ffa_duplas = false
	sim.ffa_n = int(arg["n"])
	sim.my_cls = arg["heroi"]
	sim.foe_cls = outros.slice(0, sim.ffa_n - 1)
	sim.enemy_cls = sim.foe_cls[0]
	_jogar("mapa_modular")
	for m in sim.P:
		print("LINHA ascensao %s pontos=%d abates=%d quedas=%d dano=%d lugar=%d" % [m.cls, sim.pontos_time[m.team], m.kills, m.deaths, m.dmg_done, sim.ffa_rank(m)])


func _runas(i: int) -> void:
	var outros: Array = sim.ORDER.filter(func(c): return not c in [arg["heroi"], arg["contra"]])
	outros.shuffle()
	var quatro: Array = outros.slice(0, 4)
	var troca := i % 2 == 1   # metade das partidas do outro lado do mapa
	sim.mode = "runas"
	sim.my_cls = arg["contra"] if troca else arg["heroi"]
	sim.ally_cls = quatro.duplicate()
	sim.foe_cls = [arg["heroi"] if troca else arg["contra"]] + quatro
	sim.enemy_cls = sim.foe_cls[0]
	_jogar("mapa_runas")
	var meu := 1 if troca else 0
	var dele: int = sim.pontos_time[meu]
	var rival: int = sim.pontos_time[1 - meu]
	print("LINHA runas %s x %s venceu=%d placar=%d/%d tempo=%d" % [arg["heroi"], arg["contra"], int(dele > rival), dele, rival, sim.match_t])
	for m in sim.P:
		if m.cls in [arg["heroi"], arg["contra"]]:
			print("   %s abates=%d quedas=%d ajudas=%d dano=%d" % [m.cls, m.kills, m.deaths, m.assists, m.dmg_done])


func _jogar(script: String) -> void:
	var mapa = load("res://arena3d/%s.gd" % script).new()
	sim.render3d = true
	sim.HALF3D = Vector2(mapa.larg, mapa.prof) * 0.5 * PX_POR_M
	sim.RAD = sim.HALF3D
	sim.obstacles = mapa.retangulos_obstaculo(PX_POR_M, sim.CENTER)
	sim.obstacles_tiro = mapa.retangulos_tiro(PX_POR_M, sim.CENTER)
	sim.obs_draw = mapa.moitas_obs(PX_POR_M, sim.CENTER)
	sim.spawns_mapa = _px(mapa.spawns())
	sim.spawns_times_mapa = _px(mapa.spawns_de_time()) if mapa.has_method("spawns_de_time") else []
	mapa.free()
	sim.begin()
	if sim.state != "play" or sim.P.is_empty():
		sim.start_round()
	sim.P[0].bot = true
	for passo in int(900.0 / PASSO):
		sim.tick(PASSO)
		if sim.card_open:
			sim.choose_card(maxi(0, sim.card_opts.find(sim.CARTAS.escolha_do_bot(sim, sim.P[0], sim.card_opts))))
			sim.card_open = false
		if sim.state != "play":
			break


func _px(pontos: Array) -> Array:
	return pontos.map(func(q): return sim.CENTER + Vector2(float(q[0]), float(q[1])) * PX_POR_M)
