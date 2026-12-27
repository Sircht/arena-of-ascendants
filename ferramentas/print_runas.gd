extends SceneTree
# Fotos da Disputa das Runas: menu, seleção, loading, partida, captura, placar e fim.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_runas.gd -- <pasta> [menu|jogo] [minimapa|pontes|estatuas|canal|tela]

var out := "user://prints-runas"
var parte := "jogo"
var cena


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	if a.size() > 1:
		parte = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	if parte == "menu":
		_menu()
	else:
		_jogo()


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame


# adianta a partida sem desenhar cada passo (PC sem placa de vídeo leva segundos por quadro)
func _simular(pronto: Callable) -> void:
	for i in range(600):
		for m in cena.sim.P.slice(1):
			m.lock = 1.0   # os bots ficam parados na pose
			m.hp = maxf(m.hp, m.maxhp * 0.3)
		cena.sim.step()
		if pronto.call():
			break
	await _esperar(4)


func _menu() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await _esperar(10)
	g.acc_name = "Jogador"
	g.go_hub()
	g.UIH.JOGAR.modo_escolhido = "runas"
	await _esperar(40)
	await _salvar("menu")
	g.mode = "runas"
	g.UIH.go_select(g, "runas")
	await _esperar(40)
	await _salvar("selecao")
	g.go_hub()
	g.UILAN.open(g, true)
	await _esperar(10)
	if g.net.role != "host":
		g.net.host("Runas")
	g.net.host_set_cfg({"modo": "runas"})
	g.UILAN.config_aberta = true
	await _esperar(20)
	await _salvar("sala")
	quit(0)


func _jogo() -> void:
	seed(3)
	Engine.set_meta("arena3d_partida", {"acc_name": "Jogador", "f_name": "Jogador", "acc_title": "", "my_cls": "war",
		"diff": 1, "mode": "runas", "ally_cls": ["arc", "mag", "brom", "ves"], "foe_cls": ["vorana", "aion", "dk", "atlas", "daiken"],
		"bot_names": ["Kael", "Mira", "Toran", "Lys", "Orin", "Zefa", "Bruma", "Ivo", "Nara"]})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	var sim = null
	var tirou := false
	for i in range(6000):
		await process_frame
		sim = cena.sim
		if not tirou and i == 12:
			tirou = true
			await _salvar("loading")
		if sim != null and sim.state == "play" and not sim.runas.is_empty():   # no aquecimento o estado também é "play"
			break
	if sim == null or sim.P.size() != 10:
		push_error("print_runas: a partida nao comecou")
		quit(1)
		return
	await _esperar(25)
	await _salvar("inicio")
	var eu = sim.P[0]
	sim.proj.clear()
	sim.areas.clear()
	for m in sim.P:
		m.bot = false
		m.fire = false
		m.mx = 0.0
		m.my = 0.0
		if m.hp <= 0.0:
			sim.respawn(m)
		m.hp = m.maxhp * (1.0 - 0.12 * m.slot)
		m.lock = 30.0 if m != eu else 0.0
	var r: Dictionary = sim.runas["lista"][0]
	var C := Vector2(float(r["x"]), float(r["y"]))
	var lugares := [Vector2(-40, 26), Vector2(-150, 70), Vector2(-190, -40), Vector2(-120, 150), Vector2(-230, 60)]
	for m in sim.P:
		var k: Vector2 = lugares[m.slot] if m.team == 0 else -lugares[m.slot] * 1.6 + Vector2(60, 0)
		m.x = C.x + k.x
		m.y = C.y + k.y
	if "pontes" in OS.get_cmdline_user_args():
		await _pontes(sim, eu)
		return
	if "estatuas" in OS.get_cmdline_user_args():
		await _estatuas(sim, eu)
		return
	sim.pontos_time = [112, 87]
	sim.runas["lista"][1]["dono"] = 0
	sim.runas["lista"][2]["dono"] = 1
	sim.runas["ciclo_t"] = 47.0
	sim.fx.banners.clear()
	sim.snap_cam()
	# clique de verdade: leva o mouse até a pedra na tela e aperta o botão esquerdo
	await _esperar(20)
	var tela: Vector2 = sim.get_viewport().get_screen_transform() * (sim.get_canvas_transform() * sim.head(C.x, C.y, 60.0))
	Input.warp_mouse(tela)
	await _esperar(6)
	await _salvar("dica")
	if "minimapa" in OS.get_cmdline_user_args():
		await _minimapa(sim)
		return
	if "tela" in OS.get_cmdline_user_args():
		await _tela(sim, eu, r)
		return
	for aperta in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = aperta
		ev.position = tela
		ev.global_position = tela
		Input.parse_input_event(ev)
		await _esperar(2)
	if "canal" in OS.get_cmdline_user_args():
		sim.set_process(false)   # as fotos põem a captura no ponto certo; a partida não corre sozinha
		await _canal(sim, eu, r)
		return
	print("CLIQUE mouse em %s, runa sob o cursor %d, canalizando %s" % [str(tela), sim.HUD_RUNAS.no_cursor(sim), str(r["quem"] == eu)])
	await _simular(func():
		sim.areas.clear()   # sobra de golpe da partida não pode interromper a foto
		sim.proj.clear()
		if r["quem"] == null:
			sim.RUNAS.pedir(sim, eu, 0)
		return r["quem"] == eu and float(r["t"]) > 2.2)
	await _salvar("captura")
	await _simular(func(): return int(r["dono"]) == 0)
	await _esperar(6)
	await _salvar("capturada")
	sim.force_board = true
	await _esperar(8)
	await _salvar("placar")
	sim.force_board = false
	sim.runas["ciclo_t"] = 0.1
	await _simular(func(): return int(sim.runas["ciclo"]) > 1)
	await _esperar(8)
	await _salvar("ciclo")
	# as duas bases: ferido na própria e dentro da inimiga
	for lado in range(2):
		eu.x = float(sim.runas["bases"][lado][0]) + 40.0
		eu.y = float(sim.runas["bases"][lado][1]) + 60.0
		eu.hp = eu.maxhp * 0.6
		sim.snap_cam()
		sim.fx.banners.clear()
		await _esperar(12)
		await _salvar("base_%d" % lado)
	sim.pontos_time[1] = 3
	sim.RUNAS.abate(sim, sim.P[6], eu)
	await _simular(func(): return sim.state == "over")
	await _esperar(8)
	await _salvar("fim")
	quit(0)


# o herói em cima de cada ponte de um lado do mapa
func _pontes(sim, eu) -> void:
	var a: Dictionary = sim.runas["lista"][0]
	var b: Dictionary = sim.runas["lista"][1]
	var ppm: float = (float(b["x"]) - float(a["x"])) / (cena.mapa.runas_m[1].x - cena.mapa.runas_m[0].x)
	for i in range(0, cena.mapa.pontes.size(), 2):
		var c: Vector2 = (cena.mapa.pontes[i]["r"] as Rect2).get_center() - cena.mapa.runas_m[0]
		eu.x = float(a["x"]) + c.x * ppm
		eu.y = float(a["y"]) + c.y * ppm
		sim.fx.banners.clear()
		sim.snap_cam()
		await _esperar(12)
		await _salvar("ponte_%d" % (i / 2))
		print("CUSTO ponte_%d: %d mil triângulos, %d chamadas de desenho" % [i / 2,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit(0)


# o herói ao pé da estátua de cada base: como aparece na partida e de perto, na mesma direção da câmera
func _estatuas(sim, eu) -> void:
	var a: Dictionary = sim.runas["lista"][0]
	var b: Dictionary = sim.runas["lista"][1]
	var ppm: float = (float(b["x"]) - float(a["x"])) / (cena.mapa.runas_m[1].x - cena.mapa.runas_m[0].x)
	for i in range(cena.mapa.estatuas_m.size()):
		var e: Vector2 = cena.mapa.estatuas_m[i]
		var c: Vector2 = e - cena.mapa.runas_m[0] + Vector2(-signf(e.x) * 3.4, 1.5)
		eu.x = float(a["x"]) + c.x * ppm
		eu.y = float(a["y"]) + c.y * ppm
		sim.fx.banners.clear()
		sim.snap_cam()
		await _esperar(12)
		await _salvar("estatua_%d" % i)
		print("CUSTO estatua_%d: %d mil triângulos, %d chamadas de desenho" % [i,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		var cam := Camera3D.new()
		cena.add_child(cam)
		cam.global_transform = root.get_camera_3d().global_transform
		cam.fov = 32.0
		cam.global_position = Vector3(e.x, 3.6, e.y) + cam.global_transform.basis.z * 14.0
		cam.make_current()
		await _salvar("estatua_%d_perto" % i)
		cam.queue_free()
		eu.x = float(a["x"]) + (e.x - cena.mapa.runas_m[0].x) * ppm   # atrás dela: a pedra abre para mostrar o herói
		eu.y = float(a["y"]) + (e.y - cena.mapa.runas_m[0].y - 2.6) * ppm
		sim.snap_cam()
		await _esperar(12)
		await _salvar("estatua_%d_atras" % i)
	quit(0)


# minimapa: ajuste com o mouse de verdade (arrasta, puxa o canto), depois com zoom na partida
func _minimapa(sim) -> void:
	var M = sim.MINIMAPA
	sim.settings["mapa_tam"] = 1.0
	M.restaurar(sim)
	var r: Dictionary = sim.runas["lista"][0]
	r["quem"] = sim.P[1]
	r["t"] = 2.6
	sim.UIPA.open(sim)
	sim.UIPA.press(sim, "config")
	await _esperar(6)
	await _salvar("config")
	sim.UIPA.press(sim, "minimapa")
	await _esperar(6)
	await _salvar("ajuste")
	var q: Rect2 = M.quadro(sim)
	await _arrasta(sim, q.get_center(), q.get_center() + Vector2(0, -330))
	q = M.quadro(sim)
	await _arrasta(sim, q.position, q.position + Vector2(-110, -60))
	print("AJUSTE antes %s depois %s" % [q, M.quadro(sim)])
	await _salvar("ajuste_movido")
	sim.pause_open = false
	await _esperar(6)
	await _salvar("movido")
	M.restaurar(sim)
	sim.settings["mapa_tam"] = 1.6
	sim.settings["mapa_zoom"] = 2.0
	sim.settings["mapa_simb"] = 1.4
	await _esperar(6)
	await _salvar("zoom")
	M.restaurar(sim)
	sim.UIPA.save_settings(sim)
	quit(0)


func _arrasta(sim, de: Vector2, ate: Vector2) -> void:
	for passo in range(12):
		var tela: Vector2 = sim.get_viewport().get_screen_transform() * (sim.get_canvas_transform() * de.lerp(ate, clampf((passo - 1) / 9.0, 0.0, 1.0)))
		var ev: InputEventMouse
		if passo in [0, 11]:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = passo == 0
		else:
			ev = InputEventMouseMotion.new()
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		ev.position = tela
		ev.global_position = tela
		Input.parse_input_event(ev)
		await _esperar(1)


# a tela da luta inteira: aliado caído, runa sendo capturada, abates na lista, pontos perdidos e fim do ciclo
func _tela(sim, eu, r: Dictionary) -> void:
	sim.set_process(false)
	eu.cd["q"] = 5.9
	eu.cd["r"] = 39.0
	sim.P[1].hp = 0.0
	sim.P[1].respawn = 7.4
	sim.P[2].hp = sim.P[2].maxhp * 0.2
	r.merge({"quem": eu, "t": 2.4}, true)
	for par in [[eu, sim.P[6], "q"], [sim.P[7], sim.P[1], "r"]]:
		sim.feed.push_front({"k": par[0], "v": par[1], "a": 1, "t": 5.0, "src": par[2], "kc": par[0].cls, "vc": par[1].cls})
	await _quadros(sim, 9)
	await _salvar("tela")
	sim.runas["ciclo_t"] = 14.0
	r["quem"] = null
	r["dono"] = 0
	sim.HUD_RUNAS._desconto(1, 6, 60.0)
	sim.HUD_RUNAS.avisar(sim)
	for i in range(8):
		sim.fx.update(0.05)
	await _quadros(sim, 9)
	await _salvar("tela_fim_do_ciclo")
	quit(0)


func _quadros(sim, n: int) -> void:
	for i in range(n):
		sim.queue_redraw()
		await process_frame


# a canalização do começo ao fim: três momentos, a onda da captura e o inimigo capturando
func _canal(sim, eu, r: Dictionary) -> void:
	for quem in [eu, sim.P[6]]:
		var nome := "meu" if quem == eu else "inimigo"
		r["dono"] = -1
		quem.lock = 0.0
		if quem != eu:
			quem.x = float(r["x"]) + 55.0
			quem.y = float(r["y"]) + 20.0
		for m in sim.P:
			if m != quem:   # ninguém por perto para interromper
				m.x = float(r["x"]) - 150.0 - m.slot * 40.0
				m.y = float(r["y"]) + (60.0 if m.team == 0 else 150.0)
		r.merge({"quem": quem, "t": 0.0}, true)
		for t in [0.8, 2.2, 3.5]:
			r["t"] = t
			sim.areas.clear()
			sim.proj.clear()
			for q in range(9):
				sim.queue_redraw()
				await process_frame
			await _salvar("canal_%s_%d" % [nome, int(t * 10)])
		if r["quem"] != null:
			sim.RUNAS._capturar(sim, 0, quem)
		sim.queue_redraw()
		await _esperar(12)
		await _salvar("canal_%s_fim" % nome)
	quit(0)
