extends SceneTree
# Prova da espada única do Aion: Tecelão sem espada e com círculos nas mãos,
# tecla C para Ponteiro com só a espada da mão do modelo, tecla C de volta.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_aion_espada_unica.gd -- <pasta>

var cena
var out := "user://prints-aion-espada-unica"
var quadro_gif := 0
var jogador


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "aion", "diff": 0, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	cena.largura_override = 13.0
	root.add_child(cena)
	_rodar()


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _esperar(quadros: int, gravar := false) -> void:
	for i in range(quadros):
		if jogador != null:
			jogador.aion_marcador_ativo = 0
		await process_frame
		if gravar and i % 4 == 0:
			await _salvar("gif_%02d" % quadro_gif)
			quadro_gif += 1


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
		push_error("print_aion_espada_unica: partida nao comecou")
		quit(1)
		return
	var m = sim.P[0]
	jogador = m
	var foe = sim.P[1]
	foe.bot = false
	m.hp = m.maxhp
	foe.hp = foe.maxhp
	m.x = cena.CENTRO.x - 330.0
	m.y = cena.CENTRO.y + 180.0
	foe.x = cena.CENTRO.x + 420.0
	foe.y = cena.CENTRO.y
	m.ax = m.x + 80.0
	m.ay = m.y
	m.f = 0.0
	m.aion_forma = 0
	m.cd["f"] = 0.0
	m.lock = 0.0
	sim.fx.banners.clear()
	await _esperar(12, true)
	await _salvar("01_tecelao_circulos_maos_sem_espada")
	print("forma antes do C: ", m.aion_forma)
	m.pf = true
	await _esperar(20, true)
	await _salvar("02_ponteiro_uma_espada_na_mao")
	print("forma depois do C: ", m.aion_forma)
	m.cd["f"] = 0.0
	m.lock = 0.0
	m.pf = true
	await _esperar(20, true)
	await _salvar("03_tecelao_de_volta_sem_espada")
	print("forma final: ", m.aion_forma)
	quit(0 if int(m.aion_forma) == 0 else 1)
