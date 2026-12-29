extends SceneTree
# godot --headless -s ferramentas/medir_arena.gd
func _initialize() -> void:
	call_deferred("medir")

func medir() -> void:
	var g = load("res://main.gd").new()
	g.headless = true
	g.auto_play = true
	g.acc_name = "Teste"
	root.add_child(g)
	g.set_process(false)
	seed(731)
	var inicio := Time.get_ticks_usec()
	g.load_props()
	g.load_arena("arena")
	print("mapa_us=", Time.get_ticks_usec() - inicio, " props=", g.prop_tex.size())
	var tempos: Array[int] = []
	var tiros := 0
	for partida in range(3):
		g.mode = "3x3"
		g.my_cls = g.ORDER[0]
		g.enemy_cls = g.ORDER[3]
		g.ally_cls = [g.ORDER[1], g.ORDER[2]]
		g.foe_cls = [g.ORDER[3], g.ORDER[4], g.ORDER[5]]
		g.score = [0, 0]
		g.team_kills = [0, 0]
		g.match_t = 0.0
		g.start_round()
		for i in range(600):
			inicio = Time.get_ticks_usec()
			g.tick(1.0 / 30.0)
			tempos.append(Time.get_ticks_usec() - inicio)
			tiros += g.proj.size()
			if g.state != "play" and g.state != "over":
				break
	tempos.sort()
	print("ticks=", tempos.size(), " proj_ticks=", tiros, " p50_us=", tempos[tempos.size()/2],
		" p95_us=", tempos[tempos.size()*95/100], " p99_us=", tempos[tempos.size()*99/100],
		" pico_bytes=", OS.get_static_memory_peak_usage())
	quit()
