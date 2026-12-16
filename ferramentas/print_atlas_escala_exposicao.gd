extends SceneTree
# Prova real: Atlas do jogador em partida, camera e HUD do jogo.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_atlas_escala_exposicao.gd -- <pasta>

var cena
var out := "user://prints-atlas-escala-exposicao"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "ADM", "my_cls": "atlas", "diff": 2, "ffa_n": 6})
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
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _rodar() -> void:
	var sim = null
	for i in range(2400):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			_apertar(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_atlas_escala_exposicao: partida nao comecou")
		quit(1)
		return
	var m = sim.P[0]
	print("jogador: ", m.cls, " lutadores: ", sim.P.size())
	m.bot = false
	m.hp = m.maxhp
	m.x = cena.CENTRO.x - 260.0
	m.y = cena.CENTRO.y + 150.0
	m.f = -0.7
	for j in range(1, sim.P.size()):
		sim.P[j].stun = 99.0
		sim.P[j].x = cena.CENTRO.x + 420.0
		sim.P[j].y = cena.CENTRO.y - 320.0
	# um heroi comum do lado, para comparar escala na mesma camera
	sim.P[1].x = m.x + 190.0
	sim.P[1].y = m.y + 20.0
	print("comparacao: ", sim.P[1].cls)
	sim.fx.banners.clear()
	cena.cam_alvo = cena._mundo(m.x, m.y)
	for quadro in range(45):
		await process_frame
	await _salvar("atlas_partida_escala_exposicao")
	# quadros andando para o GIF, mesma camera de partida
	for quadro in range(36):
		m.mx = 0.55
		m.my = -0.35
		m.f = atan2(m.my, m.mx)
		cena.cam_alvo = cena._mundo(m.x, m.y)
		await process_frame
		if quadro % 3 == 0:
			await _salvar("quadro_%02d" % (quadro / 3))
	m.mx = 0.0
	m.my = 0.0
	quit(0)
