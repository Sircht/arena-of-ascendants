extends SceneTree
# Evidência do piloto VFX Unreal licenciado: Valeron, Brom e explosão.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_vfx_piloto.gd -- <pasta>

var cena
var out := "user://prints-vfx-piloto"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "ADM", "my_cls": "war", "diff": 1, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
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


func _esperar(n: int) -> void:
	for i in range(n):
		await process_frame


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
		push_error("print_vfx_piloto: partida não começou")
		quit(1)
		return
	var m = sim.P[0]
	var outro = sim.P[1]
	m.bot = false
	outro.bot = false
	outro.stun = 99.0
	outro.root = 99.0
	outro.lock = 99.0
	var base: Vector2 = cena.CENTRO + Vector2(-80.0, 80.0)
	m.x = base.x
	m.y = base.y
	m.f = 0.0
	m.ax = m.x + 160.0
	m.ay = m.y
	outro.x = base.x + 150.0
	outro.y = base.y
	cena.cam_alvo = cena._mundo(base.x + 40.0, base.y)
	sim.rodada_t = 0.0
	sim.zone_manager.tempo = 0.0
	await _esperar(8)

	# Valeron slash e trilha, repetido para vídeo e print no pico.
	for ciclo in range(3):
		sim.fx.vfx3d("slash_valeron", m.x, m.y, 0.0, 78.0, Color(1, 0.5, 0.15), 0.0, ciclo == 2)
		await _esperar(6)
		if ciclo == 2:
			await _salvar("valeron_slash.png")
		await _esperar(16)

	# Brom shockwave e rachadura.
	for ciclo in range(2):
		sim.fx.vfx3d("shockwave_brom", outro.x, outro.y, 0.0, 135.0, Color(1, 0.55, 0.2), 0.0, true)
		await _esperar(8)
		if ciclo == 1:
			await _salvar("brom_shockwave_rachadura.png")
		await _esperar(24)

	# Explosão ult Valeron e Eclipse Nyxar, cores diferentes.
	sim.fx.vfx3d("explosao", outro.x, outro.y, 0.0, 110.0, Color(1, 0.42, 0.1), 0.0, true)
	await _esperar(9)
	await _salvar("explosao_ult.png")
	await _esperar(28)
	sim.fx.vfx3d("explosao", outro.x, outro.y, 0.0, 120.0, Color(0.62, 0.28, 1), 0.0, true)
	await _esperar(9)
	await _salvar("explosao_eclipse.png")
	await _esperar(30)
	print("vfx piloto: prints em ", out)
	quit(0)
