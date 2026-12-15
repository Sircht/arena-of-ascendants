extends SceneTree
# Prova visual: fila única de avisos (caiu espera venceu e placar) e
# invisibilidade da Vesper na visão própria e na visão inimiga.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_avisos_vesper.gd -- <pasta>

var cena
var out := "user://prints-avisos-vesper"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "ves", "diff": 0, "ffa_n": 2})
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
		push_error("print_avisos_vesper: partida nao comecou")
		quit(1)
		return
	var m = sim.P[0]
	var foe = sim.P[1]
	foe.bot = false
	m.hp = m.maxhp
	foe.hp = foe.maxhp
	m.x = cena.CENTRO.x - 60.0
	m.y = cena.CENTRO.y
	foe.x = cena.CENTRO.x + 60.0
	foe.y = cena.CENTRO.y
	await _esperar(20)
	# fila de avisos: caiu primeiro, venceu interrompe, placar, depois caiu
	sim.fx.banners.clear()
	sim.fx.banner("VOCÊ CAIU", Color(1, 0.45, 0.4), 34, 1.6, 200.0)
	await _esperar(12)
	await _salvar("avisos_01_caiu")
	sim.fx.banner("VOCÊ VENCEU O ROUND!", Color(1, 0.85, 0.4), 40, 1.6, 200.0)
	sim.fx.banner("2 x 1", Color(1, 1, 1), 30, 1.2, 250.0)
	for quadro in range(14):
		await _esperar(7)
		await _salvar("avisos_gif_%02d" % quadro)
	# Vesper invisível, visão própria: silhueta ciano, anel, barra e rótulo
	sim.fx.banners.clear()
	m.cd["s"] = 0.0
	m.lock = 0.0
	m.ax = m.x + 200.0
	m.ay = m.y
	m.ps = true
	for quadro in range(10):
		await _esperar(4)
		await _salvar("vesper_propria_gif_%02d" % quadro)
	await _salvar("vesper_visao_propria")
	print("invis restante: ", m.invis_t)
	# visão inimiga: troca quem é o jogador local, Vesper invisível some
	m.invis_t = 1.5
	sim.P[0] = foe
	sim.P[1] = m
	for quadro in range(10):
		await _esperar(4)
		await _salvar("vesper_inimiga_gif_%02d" % quadro)
	await _salvar("vesper_visao_inimiga")
	print("seen_by inimigo: ", sim.seen_by(foe.team, m))
	quit(0)
