extends SceneTree
# Fotos da Disputa das Runas: menu, seleção, loading, partida, captura, placar e fim.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_runas.gd -- <pasta> [menu|jogo]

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
	for aperta in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = aperta
		ev.position = tela
		ev.global_position = tela
		Input.parse_input_event(ev)
		await _esperar(2)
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
