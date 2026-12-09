extends SceneTree
# Relatório de balanceamento SEM IA: roda partidas bot x bot em alta velocidade e mostra
# quem ganha de quem, quanto dura a luta e de onde vem o dano de cada herói.
# Rode com ferramentas\balancear.bat (Windows) ou:
#   godot --headless --path . --script res://ferramentas/balancear.gd -- --partidas 10 --modo ambos --dificuldade 2
# Resultado: relatorios/balanceamento.txt e relatorios/balanceamento.csv

const STEP := 1.0 / 30.0
var sim
var args := {"partidas": "8", "modo": "ambos", "dificuldade": "2"}


func _initialize() -> void:
	var ua := OS.get_cmdline_user_args()
	var i := 0
	while i < ua.size():
		var a: String = ua[i]
		if a.begins_with("--") and i + 1 < ua.size():
			args[a.substr(2)] = ua[i + 1]
			i += 1
		i += 1
	sim = load("res://main.gd").new()
	sim.headless = true
	sim.auto_play = true
	sim.acc_name = "Bot A"
	root.add_child(sim)


var started := false


# as partidas rodam no primeiro quadro (antes disso o jogo ainda não entrou na árvore)
func _process(_dt: float) -> bool:
	if started:
		return true
	started = true
	sim.set_process(false)
	run_all()
	return true


func run_all() -> void:
	if sim.bal_err != "":
		print("ERRO: ", sim.bal_err)
		quit(1)
		return
	sim.diff = clampi(int(args["dificuldade"]), 0, 2)
	var n := maxi(1, int(args["partidas"]))
	var report := PackedStringArray()
	var csv := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	report.append("RELATÓRIO DE BALANCEAMENTO  -  %s" % Time.get_datetime_string_from_system(false, true))
	report.append("Bots na dificuldade %s, %d partidas por confronto. Gerado por ferramentas/balancear.gd" % [sim.DIFF_NAMES[sim.diff], n])
	report.append("Lembrete: bot x bot mostra tendências, não substitui jogar. Diferenças pequenas (< 10%) costumam ser ruído.")
	report.append("")
	if args["modo"] in ["1x1", "ambos"]:
		run_1x1(n, report, csv)
	if args["modo"] in ["3x3", "ambos"]:
		run_3x3(n * 3, report, csv)
	report.append("Tempo de execução: %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var dir := ProjectSettings.globalize_path("res://relatorios")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + "/balanceamento.txt", FileAccess.WRITE)
	f.store_string("\n".join(report))
	f.close()
	f = FileAccess.open(dir + "/balanceamento.csv", FileAccess.WRITE)
	f.store_string("\n".join(csv))
	f.close()
	print("\n".join(report))
	print("\nSalvo em: ", dir)
	quit(0)


# roda uma partida até o fim (ou até o limite de tempo) e devolve o resumo
func play_match(mode: String, a: String, b: String, allies: Array = [], foes: Array = []) -> Dictionary:
	sim.mode = mode
	sim.my_cls = a
	sim.enemy_cls = b
	sim.ally_cls = allies
	sim.foe_cls = foes if mode == "3x3" else [b]
	sim.score = [0, 0]
	sim.team_kills = [0, 0]
	sim.match_t = 0.0
	sim.overtime = false
	sim.gtime = 0.0
	sim.start_round()
	var cap := int((sim.gv("tempo_partida_3x3", 180.0) + 90.0) / STEP) if mode == "3x3" else int(300.0 / STEP)
	var frames := 0
	var players: Array = sim.P
	while (sim.state == "play" or sim.state == "over") and frames < cap:
		sim.tick(STEP)
		frames += 1
		if sim.state == "play" or sim.state == "over":
			players = sim.P
	var winner := -1
	if mode == "3x3":
		if sim.team_kills[0] != sim.team_kills[1]:
			winner = 0 if sim.team_kills[0] > sim.team_kills[1] else 1
	elif sim.score[0] != sim.score[1]:
		winner = 0 if sim.score[0] > sim.score[1] else 1
	return {"winner": winner, "time": sim.gtime, "timeout": frames >= cap, "P": players}


func pct(x: float) -> String:
	return "%3d%%" % int(round(x * 100.0))


func run_1x1(n: int, report: PackedStringArray, csv: PackedStringArray) -> void:
	var order: Array = sim.ORDER
	var wins := {}
	var games := {}
	var dur := {}
	var src := {}
	var dealt := {}
	var timeouts := 0
	for c in order:
		wins[c] = 0
		games[c] = 0
		src[c] = {}
		dealt[c] = 0.0
		for d in order:
			wins[c + ">" + d] = 0
			games[c + ">" + d] = 0
	for a in order:
		for b in order:
			if a == b:
				continue
			for k in range(n):
				var r := play_match("1x1", a, b)
				if r["timeout"]:
					timeouts += 1
				dur[a + ">" + b] = dur.get(a + ">" + b, 0.0) + r["time"]
				for side in range(2):
					var me: String = a if side == 0 else b
					var other: String = b if side == 0 else a
					games[me] += 1
					games[me + ">" + other] += 1
					if r["winner"] == side:
						wins[me] += 1
						wins[me + ">" + other] += 1
					var f = r["P"][side]
					dealt[me] += f.dmg_done
					for s in f.dmg_src:
						src[me][s] = src[me].get(s, 0.0) + f.dmg_src[s]
			print("1x1 %s x %s ok" % [a, b])
	report.append("==================== 1 x 1 ====================")
	report.append("Taxa de vitória geral (50% = equilibrado):")
	for c in order:
		var w := float(wins[c]) / maxf(1.0, games[c])
		var tag := ""
		if w >= 0.58:
			tag = "   <-- FORTE demais?"
		elif w <= 0.42:
			tag = "   <-- FRACO?"
		report.append("  %-22s %s  (%d partidas, dano médio por partida %d)%s" % [sim.CLS[c]["name"], pct(w), games[c], int(dealt[c] / maxf(1.0, games[c])), tag])
	report.append("")
	report.append("Confrontos (linha vence coluna):")
	var head := "  %-10s" % ""
	for d in order:
		head += "%8s" % d
	report.append(head)
	csv.append("modo,heroi,contra,vitorias,partidas,taxa")
	for c in order:
		var line := "  %-10s" % c
		for d in order:
			if c == d:
				line += "%8s" % "-"
			else:
				var w := float(wins[c + ">" + d]) / maxf(1.0, games[c + ">" + d])
				line += "%8s" % pct(w)
				csv.append("1x1,%s,%s,%d,%d,%.3f" % [c, d, wins[c + ">" + d], games[c + ">" + d], w])
		report.append(line)
	report.append("")
	var tot := 0.0
	var cnt := 0
	for k in dur:
		tot += dur[k]
		cnt += n
	report.append("Duração média de uma partida (melhor de 3): %.1f s   |   partidas que bateram o limite: %d" % [tot / maxf(1.0, cnt), timeouts])
	report.append("")
	report.append("De onde vem o dano (b = básico, q, e, r = ultimate, s = shift):")
	csv.append("")
	csv.append("modo,heroi,skill,dano_total,parcela")
	for c in order:
		var total := 0.0
		for s in src[c]:
			total += src[c][s]
		var parts := []
		for s in ["b", "q", "e", "r", "s"]:
			if src[c].has(s):
				parts.append("%s %s" % [s, pct(src[c][s] / maxf(1.0, total))])
				csv.append("1x1,%s,%s,%d,%.3f" % [c, s, int(src[c][s]), src[c][s] / maxf(1.0, total)])
		report.append("  %-10s %s" % [c, "   ".join(parts)])
	report.append("")


func run_3x3(n: int, report: PackedStringArray, csv: PackedStringArray) -> void:
	var order: Array = sim.ORDER
	var st := {}
	for c in order:
		st[c] = {"games": 0, "wins": 0, "k": 0, "d": 0, "a": 0, "dmg": 0.0}
	var timeouts := 0
	var dur := 0.0
	for k in range(n):
		var pool: Array = order.duplicate()
		pool.shuffle()
		var a: String = pool[0]
		var allies: Array = [pool[1 % pool.size()], pool[2 % pool.size()]]
		var foes: Array = order.duplicate()
		foes.shuffle()
		foes = foes.slice(0, 3)
		var r := play_match("3x3", a, foes[0], allies, foes)
		dur += r["time"]
		if r["timeout"]:
			timeouts += 1
		for f in r["P"]:
			var s: Dictionary = st[f.cls]
			s["games"] += 1
			if r["winner"] == f.team:
				s["wins"] += 1
			s["k"] += f.kills
			s["d"] += f.deaths
			s["a"] += f.assists
			s["dmg"] += f.dmg_done
		if k % 3 == 2:
			print("3x3 %d/%d ok" % [k + 1, n])
	report.append("==================== 3 x 3 ====================")
	report.append("%d partidas com times sorteados. Duração média %.1f s, limite atingido em %d." % [n, dur / maxf(1.0, n), timeouts])
	report.append("  %-22s %8s %8s %8s %8s %10s" % ["herói", "vitória", "K", "D", "A", "dano"])
	csv.append("")
	csv.append("modo,heroi,aparicoes,taxa_vitoria,k_media,d_media,a_media,dano_medio")
	for c in order:
		var s: Dictionary = st[c]
		var g := maxf(1.0, s["games"])
		var w: float = s["wins"] / g
		var tag := "   <-- FORTE demais?" if w >= 0.58 else ("   <-- FRACO?" if w <= 0.42 else "")
		report.append("  %-22s %8s %8.1f %8.1f %8.1f %10d%s" % [sim.CLS[c]["name"], pct(w), s["k"] / g, s["d"] / g, s["a"] / g, int(s["dmg"] / g), tag])
		csv.append("3x3,%s,%d,%.3f,%.2f,%.2f,%.2f,%d" % [c, s["games"], w, s["k"] / g, s["d"] / g, s["a"] / g, int(s["dmg"] / g)])
	report.append("")
