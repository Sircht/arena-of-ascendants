extends SceneTree
# Executar com -- <pasta> treino ou -- <pasta> ffa
func _initialize():
	var args = OS.get_cmdline_user_args()
	Engine.set_meta("arena3d_partida", {"my_cls":"war","mode":args[1],"ffa_n":8,"acc_name":"Teste","f_name":"Teste","diff":1})
	var cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child.call_deferred(cena)
	for i in range(360):
		await process_frame
		if cena.sim == null: continue
		var sim = cena.sim
		if cena.carregando: continue
		# Pular a espera do versus apenas na prova local com bots.
		if sim.state == "vs" and sim.mode == "ffa": sim.start_round()
		if sim.P.is_empty() or cena.corpos.is_empty(): continue
		if sim.state == "play":
			sim.card_open=false
			var mod = cena.corpos[0].get_node("Modelo3D")
			if not mod.visible: continue
			print(sim.mode," ",sim.P[0].cls," ",mod.estado," ",mod.cfg.modelo," ",sim.P.size())
			# A abertura em main.gd dura 1,6 s. Esperar também o aviso de rodada.
			await create_timer(1.85).timeout
			print("captura ",sim.state," ",mod.estado)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(args[0]+"/"+args[1]+".png")
			quit()
			return
	print("Sem captura ",cena.sim.state)
	quit(1)
