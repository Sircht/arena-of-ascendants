extends SceneTree
# Prova visual: Marca da Morte da Vesper (E) com símbolo sobre a cabeça do
# alvo seguindo a pessoa andando, sem símbolo no chão.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_marca_vesper.gd -- <pasta>

var cena
var out := "user://prints-marca-vesper"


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
		push_error("print_marca_vesper: partida nao comecou")
		quit(1)
		return
	var m = sim.P[0]
	var foe = sim.P[1]
	foe.bot = false
	m.hp = m.maxhp
	foe.hp = foe.maxhp
	m.x = cena.CENTRO.x - 70.0
	m.y = cena.CENTRO.y
	foe.x = cena.CENTRO.x + 70.0
	foe.y = cena.CENTRO.y
	await _esperar(20)
	# E da Vesper mirando no inimigo
	m.ax = foe.x
	m.ay = foe.y
	m.cd["e"] = 0.0
	m.lock = 0.0
	sim.SK["ves"].e_marca(sim, m)
	print("ves_marcado_t: ", foe.ves_marcado_t)
	await _esperar(8)
	await _salvar("marca_cabeca_01")
	# alvo anda em círculo: símbolo tem que ir junto, sobre a cabeça
	for quadro in range(16):
		var ang := TAU * float(quadro) / 16.0
		foe.x = cena.CENTRO.x + 70.0 + cos(ang) * 55.0
		foe.y = cena.CENTRO.y + sin(ang) * 40.0
		foe.f = ang + PI * 0.5
		await _esperar(5)
		await _salvar("marca_gif_%02d" % quadro)
	await _salvar("marca_cabeca_02")
	print("ves_marcado_t fim: ", foe.ves_marcado_t)
	quit(0)
