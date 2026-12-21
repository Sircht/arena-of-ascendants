extends SceneTree
# Lyra na partida REAL (arena3d/jogo_base.tscn), com câmera, luz, HUD e bots do jogo.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/prova_lyra_partida.gd -- <pasta> <treino|ffa> [zoom]
# Roteiro pela entrada da simulação: parada, corre, toque, carga completa, Q, E, R e SHIFT.
# zoom em metros de largura (só para a prova de perto); sem ele fica a câmera normal da partida.
const CTRL := preload("res://nucleo/controles.gd")
const ROTEIRO := [[0, "parada"], [6, "corre"], [20, "toque"], [34, "carga"], [70, "solta"], [90, "q"], [112, "e"], [132, "r"], [164, "shift"], [184, "fim"]]
var cena
var pasta := ""
var zoom := 0.0
var alvo := Vector2.ZERO
var base := Vector2.ZERO


func _initialize() -> void:
	_rodar.call_deferred()


func _solta() -> void:
	for a in ["cima", "baixo", "esq", "dir", "ataque"]:
		Input.action_release(CTRL.A(a))


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	pasta = args[0]
	var modo: String = args[1]
	zoom = float(args[2]) if args.size() > 2 else 0.0
	DirAccess.make_dir_recursive_absolute(pasta)
	Engine.set_meta("arena3d_partida", {"my_cls": "arc", "mode": modo, "ffa_n": 6, "acc_name": "Lyra", "f_name": "Lyra", "diff": 1})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	var esperas := 0
	while esperas < 4000:
		esperas += 1
		await process_frame
		if cena.sim == null or cena.carregando:
			continue
		if cena.sim.state == "vs":
			cena.sim.start_round()
		if cena.sim.state == "play" and not cena.corpos.is_empty() and cena.corpos[0].get_node("Modelo3D").visible:
			break
	var sim = cena.sim
	var m = sim.P[0]
	print("PROVA LYRA: modo=%s estado=%s cls=%s modelo=%s lutadores=%d" % [sim.mode, sim.state, m.cls, cena.corpos[0].get_node("Modelo3D").cfg.modelo, sim.P.size()])
	await create_timer(1.9).timeout
	base = Vector2(m.x, m.y)
	sim.mira3d = func(): return alvo
	var q := 0
	var fase := ""
	while true:
		var t := q
		for r in ROTEIRO:
			if t == int(r[0]):
				fase = str(r[1])
				_solta()
				m = sim.P[0]
				m.hp = m.maxhp
				match fase:
					"corre": Input.action_press(CTRL.A("cima"))
					"toque": Input.action_press(CTRL.A("ataque"))
					"carga": Input.action_press(CTRL.A("ataque"))
					"q", "e":
						m.cd[fase] = 0.0
						sim.queue_press(m, fase)
					"r":
						m.ult = 100.0
						sim.queue_press(m, "r")
					"shift":
						m.cd["s"] = 0.0
						sim.queue_press(m, "s")
		if fase == "fim":
			break
		if fase == "toque" and t == 22:
			_solta()
		if sim.card_open:
			sim.choose_card(0)
		m = sim.P[0]
		m.hp = m.maxhp
		alvo = Vector2(m.x + 90.0, m.y - 330.0)
		if zoom > 0.0:   # mesma câmera do jogo, só mais perto (zoom livre do painel ADM)
			sim.adm_zoom_livre = true
			sim.view_zoom = cena.ZOOM_PADRAO * 32.0 / zoom
			sim.view_zoom_target = sim.view_zoom
		# com --fixed-fps 30 cada foto avança 1/30 s, mesmo em máquina lenta
		await process_frame
		await RenderingServer.frame_post_draw
		if q % 2 == 0:
			root.get_texture().get_image().save_png(pasta.path_join("%s_%03d.png" % [modo, q]))
		if t % 4 == 0:
			var v = cena.corpos[0].get_node("Modelo3D")
			print("PROVA LYRA: q=%d fase=%s estado=%s clipe=%s tempo=%.2f" % [q, fase, v.estado, v.clipe, v.ap.current_animation_position if v.ap.is_playing() else -1.0])
		q += 1
	_solta()
	quit()
