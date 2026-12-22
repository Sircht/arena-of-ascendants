extends SceneTree
# Prova do Nocthar dentro da partida de verdade (cena, luz, câmera e regras do jogo).
# Uso: xvfb-run godot --path . --resolution 1280x720 --rendering-driver opengl3 -s res://ferramentas/nocthar_partida.gd -- <pasta> <cena,cena,...>
# Cenas: camera, corrida, basico, q, e, r, shift, dano, morte
# Grava <pasta>/<cena>_NN.png a cada PASSO quadros do jogo (relógio fixo em 60 por segundo).
const PASSO := 4
var cena
var pasta := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Engine.max_fps = 0
	Engine.set_meta("arena3d_partida", {"acc_name": "Nocthar", "f_name": "Nocthar", "acc_title": "", "my_cls": "dk", "diff": 0, "mode": "1x1", "enemy_cls": "war"})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar(a[1].split(","))


# Só desenha os quadros que grava: fora deles o jogo anda sem renderizar.
func _gravar(nome: String, quadros: int, a_cada := Callable()) -> void:
	for i in quadros:
		if a_cada.is_valid():
			a_cada.call(i)
		cena.sim.P[1].lock = 1.0      # o alvo não revida: a prova é do Nocthar
		RenderingServer.render_loop_enabled = i % PASSO == 0
		await process_frame
		if i % PASSO == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(pasta.path_join("%s_%03d.jpg" % [nome, i / PASSO]), 0.93)


func _esperar(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await process_frame


func _rodar(cenas: PackedStringArray) -> void:
	var sim = null
	for i in 3600:
		await process_frame
		sim = cena.sim
		if sim == null or cena.carregando:
			continue
		RenderingServer.render_loop_enabled = false
		if sim.state == "vs":
			sim.start_round()        # pula só a tela de versus da prova
		if sim.card_open and i % 15 == 0:
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("nocthar_partida: a partida não começou (%s)" % (str(sim.state) + " " + str(sim.card_open) if sim != null else "sem sim"))
		quit(1)
		return
	var m = sim.P[0]
	var foe = sim.P[1]
	foe.bot = false
	print("nocthar_partida: começou")
	await _esperar(110)          # some o aviso de rodada
	var c: Vector2 = cena.CENTRO
	# comandos pela entrada de verdade: mira por aqui, clique e direção pelas ações do jogo
	var alvo := [c]
	sim.mira3d = func() -> Vector2: return alvo[0]
	var tecla := func(acao: String, ligar: bool) -> void:
		if ligar:
			Input.action_press(sim.CTRL.A(acao))
		else:
			Input.action_release(sim.CTRL.A(acao))
	for nome in cenas:
		sim.adm_zoom_livre = nome != "camera"
		sim.view_zoom = float({"camera": 1.0, "r": 1.15, "e": 1.4}.get(nome, 1.9))
		sim.view_zoom_target = sim.view_zoom
		sim.fx.banners.clear()
		for f in [m, foe]:
			f.hp = f.maxhp
			f.lock = 0.0
			f.stun = 0.0
			f.kx = 0.0
			f.ky = 0.0
			f.mx = 0.0
			f.my = 0.0
			for k in f.cd:
				f.cd[k] = 0.0
		m.x = c.x - 100.0
		m.y = c.y + 70.0
		foe.x = c.x + 110.0
		foe.y = c.y + 70.0
		var mira := func(x: float, y: float) -> void:
			alvo[0] = Vector2(x, y)
			m.ax = x
			m.ay = y
			m.f = atan2(y - m.y, x - m.x)
		mira.call(foe.x, foe.y)
		await _esperar(40)
		match nome:
			"camera":
				await _gravar(nome, 3)
			"corrida":
				await _gravar(nome, 112, func(i: int) -> void:
					var g := TAU * i / 112.0
					var d := Vector2(roundf(cos(g) * 1.2), roundf(sin(g) * 1.2))
					tecla.call("dir", d.x > 0.0)
					tecla.call("esq", d.x < 0.0)
					tecla.call("baixo", d.y > 0.0)
					tecla.call("cima", d.y < 0.0)
					mira.call(m.x + d.x * 200.0, m.y + d.y * 200.0))
				for a in ["dir", "esq", "baixo", "cima"]:
					tecla.call(a, false)
			"basico":
				await _gravar(nome, 100, func(i: int) -> void:
					mira.call(foe.x, foe.y)
					tecla.call("ataque", i < 60))
				tecla.call("ataque", false)
			"q":
				foe.x = c.x + 130.0
				await _gravar(nome, 120, func(i: int) -> void:
					if i < 8:
						mira.call(foe.x, foe.y)
					m.pq = i == 6)
			"e":
				foe.x = c.x + 130.0
				await _gravar(nome, 150, func(i: int) -> void:
					if i < 60:
						mira.call(foe.x - 20.0, foe.y)
					m.pe = i == 6 or i == 66)
			"r":
				foe.x = c.x + 40.0
				m.ult = 100.0
				await _gravar(nome, 210, func(i: int) -> void:
					mira.call(foe.x, foe.y)
					m.pr = i == 6)
			"shift":
				await _gravar(nome, 60, func(i: int) -> void:
					tecla.call("dir", i < 16)
					m.ps = i == 8)
			"dano":
				await _gravar(nome, 60, func(i: int) -> void:
					if i == 6:
						sim.dmg(m, 60.0, foe, {"src": "b"}))
			"morte":
				await _gravar(nome, 132, func(i: int) -> void:
					if i == 6:
						sim.dmg(m, 99999.0, foe, {"src": "b"}))
	print("nocthar_partida: ok")
	quit()
