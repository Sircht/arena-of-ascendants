extends SceneTree
# Sequência completa do Brom Berserker/Colosso com VFX do Drive.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_vfx_brom.gd -- <pasta>

var cena
var out := "user://prints-vfx-brom"
var rotulo: Label
var quadro := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "ADM", "my_cls": "brom", "diff": 1, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	var camada := CanvasLayer.new()
	camada.layer = 100
	root.add_child(camada)
	rotulo = Label.new()
	rotulo.position = Vector2(28, 88)
	rotulo.add_theme_font_size_override("font_size", 34)
	rotulo.add_theme_color_override("font_color", Color(1, 0.9, 0.72))
	rotulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	rotulo.add_theme_constant_override("shadow_offset_x", 3)
	rotulo.add_theme_constant_override("shadow_offset_y", 3)
	camada.add_child(rotulo)
	_rodar()


func _apertar(tecla: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = true
	root.push_input(ev)
	var solta := ev.duplicate()
	solta.pressed = false
	root.push_input(solta)


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _esperar(n: int, gravar := true) -> void:
	for i in range(n):
		await process_frame
		if gravar and i % 2 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("quadros/%04d.png" % quadro))
			quadro += 1


func _rodar() -> void:
	var sim = null
	for i in range(1200):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			_apertar(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_vfx_brom: partida não começou")
		quit(1)
		return
	var m = sim.P[0]
	var outro = sim.P[1]
	m.bot = false
	outro.bot = false
	outro.stun = 99.0
	outro.root = 99.0
	outro.lock = 99.0
	outro.hp = outro.maxhp * 4.0
	outro.maxhp = outro.hp
	var base: Vector2 = cena.CENTRO + Vector2(-90.0, 80.0)
	m.x = base.x
	m.y = base.y
	m.f = 0.0
	m.ax = m.x + 180.0
	m.ay = m.y
	outro.x = base.x + 150.0
	outro.y = base.y
	cena.largura_override = 18.0
	cena.cam_alvo = cena._mundo(base.x + 45.0, base.y)
	Engine.time_scale = 0.1
	sim.chat_open = false
	sim.rodada_t = 0.0
	sim.zone_manager.tempo = 0.0
	await _esperar(10, false)

	rotulo.text = "BROM  |  BÁSICO 1, MARTELADA"
	sim.fx.vfx3d("martelada_brom", m.x, m.y, 0.0, 72.0, Color(1, 0.55, 0.25), 0.0, false)
	await _esperar(5)
	await _salvar("01_basico_1.png")
	await _esperar(5)

	rotulo.text = "BROM  |  BÁSICO 2, MARTELADA PESADA"
	sim.fx.vfx3d("martelada_brom", m.x, m.y, 0.0, 84.0, Color(1, 0.25, 0.15), 0.0, true)
	await _esperar(5)
	await _salvar("02_basico_2.png")
	await _esperar(12)

	rotulo.text = "BROM  |  Q, TERREMOTO"
	sim.fx.vfx3d("shockwave_brom", m.x + 24.0, m.y, 0.0, 135.0, Color(1, 0.55, 0.2), 0.0, true)
	await _esperar(5)
	await _salvar("03_q_terremoto.png")
	await _esperar(12)

	rotulo.text = "BROM  |  E, RUGIDO"
	sim.fx.vfx3d("rugido_brom", m.x, m.y, 0.0, 160.0, Color(1, 0.55, 0.25), 0.0, true)
	await _esperar(5)
	await _salvar("04_e_rugido.png")
	await _esperar(12)

	rotulo.text = "BROM  |  R, COLOSSO DE FÚRIA"
	m.rage_t = 8.0
	sim.fx.vfx3d("colosso_brom", m.x, m.y, 0.0, 150.0, Color(1, 0.25, 0.15), 0.0, true)
	await _esperar(5)
	await _salvar("05_r_colosso.png")
	await _esperar(14)

	rotulo.text = "COLOSSO  |  BÁSICO TRANSFORMADO"
	sim.fx.vfx3d("martelada_brom", m.x, m.y, 0.0, 113.0, Color(1, 0.25, 0.15), 0.0, true)
	await _esperar(5)
	await _salvar("06_colosso_basico.png")
	await _esperar(12)

	rotulo.text = "BROM  |  SHIFT, AVALANCHE"
	for i in range(4):
		sim.fx.vfx3d("avalanche_brom", m.x + i * 34.0, m.y, 0.0, 84.0, Color(1, 0.55, 0.25), 0.0, false)
		await _esperar(4)
	await _salvar("07_shift_avalanche.png")
	await _esperar(10)
	print("vfx brom: prints em ", out)
	quit(0)
