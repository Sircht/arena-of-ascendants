extends SceneTree
# Relatório das CARTAS do todos contra todos: roda partidas só de bots e mostra, para cada carta,
# quantas vezes foi pega, a colocação média de quem pegou e quanto ela aparece no pódio.
# Uso: godot --headless --path . -s res://ferramentas/balancear_cartas.gd -- --partidas 40 --jogadores 8
# Resultado: relatorios/cartas.txt e relatorios/cartas.csv (--saida nome troca "cartas" pelo nome)
# Lembrete: é tendência de bot. Carta com poucas escolhas (< 15) é ruído.

const STEP := 1.0 / 30.0
const PX_POR_M := 24.0
var sim
var args := {"partidas": "40", "jogadores": "8", "dificuldade": "2", "saida": "cartas"}
var started := false


func _initialize() -> void:
	var ua := OS.get_cmdline_user_args()
	var i := 0
	while i < ua.size():
		if str(ua[i]).begins_with("--") and i + 1 < ua.size():
			args[str(ua[i]).substr(2)] = ua[i + 1]
			i += 1
		i += 1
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


# mapa de verdade: tamanho, paredes, moitas e nascimentos (igual a simular_ascensao_bots.gd)
func preparar_mapa() -> void:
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
	sim.diff = clampi(int(args["dificuldade"]), 0, 2)
	var n := maxi(1, int(args["partidas"]))
	var jog := clampi(int(args["jogadores"]), 4, 10)
	# por carta: escolhas, soma das colocações (0 = 1º, 1 = último), vitórias, pódios
	var st := {}
	var fam := {}
	var combos := {}   # combo secreto -> {n, pos, win}
	var t0 := Time.get_ticks_msec()
	for p in range(n):
		sim.mode = "ffa"
		sim.ffa_n = jog
		sim.my_cls = sim.ORDER[randi() % sim.ORDER.size()]
		sim.foe_cls = []
		sim.match_vs = "bots"
		preparar_mapa()
		sim.begin()
		if sim.state != "play" or sim.P.is_empty():
			sim.start_round()   # pula a tela de versus, que não existe sem janela
		sim.P[0].bot = true
		if sim.card_open:
			sim.card_open = false
		for i in range(int(900.0 / STEP)):
			sim.tick(STEP)
			if sim.card_open:
				sim.choose_card(randi() % sim.card_opts.size())
				sim.card_open = false
			if sim.state != "play":
				break
		var order: Array = sim.P.duplicate()
		order.sort_custom(func(a, b): return sim.ffa_better(a, b))
		for r in range(order.size()):
			var m = order[r]
			var pos := float(r) / float(maxi(1, order.size() - 1))
			var cont: Dictionary = sim.CARTAS.contar_familias(sim, m.cards)
			for id in m.cards:
				var s: Dictionary = st.get(id, {"n": 0, "pos": 0.0, "win": 0, "pod": 0})
				s["n"] += 1
				s["pos"] += pos
				s["win"] += 1 if r == 0 else 0
				s["pod"] += 1 if r < 3 else 0
				st[id] = s
			for cb in sim.CARTAS.combos_ativos(sim, m.cards):
				var sc: Dictionary = combos.get(str(cb["id"]), {"n": 0, "pos": 0.0, "win": 0})
				sc["n"] += 1
				sc["pos"] += pos
				sc["win"] += 1 if r == 0 else 0
				combos[str(cb["id"])] = sc
			for f in cont:
				if cont[f] >= 2:
					var s: Dictionary = fam.get(f, {"n": 0, "pos": 0.0, "win": 0})
					s["n"] += 1
					s["pos"] += pos
					s["win"] += 1 if r == 0 else 0
					fam[f] = s
		print("   partida %d/%d: 1º %s (%s)" % [p + 1, n, order[0].cls, ", ".join(order[0].cards)])
	var rep := PackedStringArray()
	var csv := PackedStringArray(["id;nome;raridade;familia;escolhas;colocacao_media;vitorias;podios"])
	rep.append("CARTAS  -  %d partidas de %d bots  -  %s" % [n, jog, Time.get_datetime_string_from_system(false, true)])
	rep.append("Colocação média: 0% = sempre 1º, 50% = no meio, 100% = sempre último. Esperado sem efeito: ~50%.")
	rep.append("Ordenado da carta que mais ajuda para a que menos ajuda. Poucas escolhas (< 15) = ruído.")
	rep.append("")
	var ids: Array = st.keys()
	ids.sort_custom(func(a, b): return st[a]["pos"] / st[a]["n"] < st[b]["pos"] / st[b]["n"])
	for id in ids:
		var s: Dictionary = st[id]
		var c: Dictionary = sim.card_by_id(id)
		var media: float = s["pos"] / float(s["n"]) * 100.0
		rep.append("%-24s %-9s %-11s escolhas %4d   colocação %3d%%   vitórias %3d   pódios %3d%s" % [str(c.get("nome", id)), str(c.get("raridade", "")),
			str(c.get("familia", "")), s["n"], roundi(media), s["win"], s["pod"], "   <- forte?" if media < 35.0 and s["n"] >= 15 else ("   <- fraca?" if media > 65.0 and s["n"] >= 15 else "")])
		csv.append("%s;%s;%s;%s;%d;%.1f;%d;%d" % [id, str(c.get("nome", id)), str(c.get("raridade", "")), str(c.get("familia", "")), s["n"], media, s["win"], s["pod"]])
	rep.append("")
	rep.append("CONJUNTOS (2+ cartas da mesma família no fim da partida)")
	for f in fam:
		var s: Dictionary = fam[f]
		rep.append("%-12s vezes %4d   colocação %3d%%   vitórias %3d" % [f, s["n"], roundi(s["pos"] / float(s["n"]) * 100.0), s["win"]])
	rep.append("")
	rep.append("COMBOS SECRETOS (ligados no fim da partida)")
	for k in combos:
		var s: Dictionary = combos[k]
		rep.append("%-20s vezes %4d   colocação %3d%%   vitórias %3d" % [k, s["n"], roundi(s["pos"] / float(s["n"]) * 100.0), s["win"]])
	rep.append("")
	rep.append("Cartas nunca escolhidas: " + ", ".join(sim.CARDS.filter(func(c): return not st.has(str(c["id"]))).map(func(c): return str(c["id"]))))
	rep.append("Tempo: %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	DirAccess.make_dir_recursive_absolute("res://relatorios")
	var f1 := FileAccess.open("res://relatorios/%s.txt" % args["saida"], FileAccess.WRITE)
	f1.store_string("\n".join(rep))
	var f2 := FileAccess.open("res://relatorios/%s.csv" % args["saida"], FileAccess.WRITE)
	f2.store_string("\n".join(csv))
	print("\n".join(rep))
	quit(0)
