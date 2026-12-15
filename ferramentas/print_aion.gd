extends SceneTree
# Prova visual do Aion jogável: partida 3D com o Aion, marca da passiva,
# Q ampliado voltando, Bolha de Duração e Fim das Eras congelando o inimigo.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_aion.gd -- <pasta>

var cena
var out := "user://prints-aion"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "aion", "diff": 0, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame


func _rodar() -> void:
	var sim = null
	for i in range(3600):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_aion: partida nao comecou")
		quit(1)
		return
	var m = sim.P[0]
	var foe = sim.P[1]
	print("classe do jogador: ", m.cls, " inimigo: ", foe.cls)
	# cena controlada: os dois no centro, inimigo marcado e Areia cheia
	foe.bot = false
	m.hp = m.maxhp
	foe.hp = foe.maxhp
	m.x = cena.CENTRO.x - 70.0
	m.y = cena.CENTRO.y
	foe.x = cena.CENTRO.x + 60.0
	foe.y = cena.CENTRO.y
	m.ax = foe.x
	m.ay = foe.y
	m.f = 0.0
	m.aion_areia = 5
	foe.aion_marcado_t = 3.0
	m.set_meta("aion_alvo", foe)
	m.set_meta("aion_marca_ate", sim.gtime + 3.0)
	m.set_meta("aion_proxima_marca", sim.gtime + 30.0)
	sim.fx.banners.clear()
	await _esperar(20)
	await _salvar("01_aion_marcado_areia_cheia")
	# Q ampliado: ida e volta, quadros para o GIF
	m.cd["q"] = 0.0
	m.lock = 0.0
	m.pq = true
	for quadro in range(36):
		await process_frame
		if quadro % 3 == 0:
			await _salvar("gif_q_%02d" % (quadro / 3))
	await _salvar("02_aion_q_ampliado")
	# Bolha de Duração em cima do inimigo
	foe.x = cena.CENTRO.x + 60.0
	foe.y = cena.CENTRO.y
	foe.kx = 0.0
	foe.ky = 0.0
	m.ax = foe.x
	m.ay = foe.y
	m.cd["e"] = 0.0
	m.lock = 0.0
	m.pe = true
	await _esperar(25)
	await _salvar("03_aion_bolha_duracao")
	# Fim das Eras: canaliza e congela o inimigo na área
	m.ult = 100.0
	m.cd["r"] = 0.0
	m.lock = 0.0
	m.pr = true
	await _esperar(50)
	await _salvar("04_aion_canalizando")
	await _esperar(45)
	await _salvar("05_aion_fim_das_eras")
	print("inimigo congelado: ", foe.frz)
	# Duas formas: Tecelão das Eras, tecla C, Ponteiro do Ocaso, volta
	m.aion_forma = 0
	m.cd["f"] = 0.0
	m.lock = 0.0
	await _esperar(15)
	await _salvar("06_aion_tecelao_das_eras")
	m.pf = true
	for quadro in range(36):
		await process_frame
		if quadro % 3 == 0:
			await _salvar("gif_forma_%02d" % (quadro / 3))
	await _salvar("07_aion_ponteiro_do_ocaso")
	m.cd["f"] = 0.0
	m.lock = 0.0
	m.pf = true
	await _esperar(20)
	await _salvar("08_aion_voltou_tecelao")
	print("forma final: ", m.aion_forma)
	quit(0)
