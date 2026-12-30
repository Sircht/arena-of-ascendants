extends SceneTree
# Benchmark gráfico 2D, com janela e VSync desligado.
func _initialize() -> void:
	call_deferred("medir")

func medir() -> void:
	var g = load("res://main.gd").new()
	g.headless = true # desativa login e áudio, mantém a janela e o desenho
	g.auto_play = true
	g.acc_name = "Teste"
	root.add_child(g)
	g.set_process(false)
	seed(731)
	g.mode = "3x3"
	g.my_cls = g.ORDER[0]
	g.enemy_cls = g.ORDER[3]
	g.ally_cls = [g.ORDER[1], g.ORDER[2]]
	g.foe_cls = [g.ORDER[3], g.ORDER[4], g.ORDER[5]]
	g.start_round()
	var tempos: Array[int] = []
	for i in range(150):
		var inicio := Time.get_ticks_usec()
		g.tick(1.0 / 30.0)
		g.queue_redraw()
		await process_frame
		if i >= 30:
			tempos.append(Time.get_ticks_usec() - inicio)
	tempos.sort()
	print("FPS=", 1e6 * tempos.size() / tempos.reduce(func(a,b): return a+b),
		" p95_us=", tempos[113], " estado=", g.state)
	quit()
