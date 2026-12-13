extends SceneTree
# Evidência dos números de dano: agrupamento por fonte, grade sem sobreposição,
# golpe grande dourado e crítico laranja com rótulo.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_numeros_combate.gd -- <pasta>
# Repetir em 1920x1080.

var cena
var out := "user://prints-numeros-combate"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "ADM", "my_cls": "war", "diff": 1, "ffa_n": 4})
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


func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame
	await RenderingServer.frame_post_draw


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	var arquivo := "%s_%dx%d.png" % [nome, img.get_width(), img.get_height()]
	img.save_png(out.path_join(arquivo))
	print("print: ", out.path_join(arquivo))


func _preparar(sim) -> void:
	var m = sim.P[0]
	m.bot = false
	m.pname = "Saint"
	m.title = "ADM"
	m.x = cena.CENTRO.x - 170.0
	m.y = cena.CENTRO.y + 90.0
	m.ax = m.x + 260.0
	m.ay = m.y - 70.0
	m.f = -0.25
	m.hp = m.maxhp * 0.82
	m.ghost_hp = m.hp
	cena.cam_alvo = cena._mundo(cena.CENTRO.x - 40.0, cena.CENTRO.y + 40.0)
	sim.rodada_t = 18.0
	sim.zone_manager.tempo = 18.0
	sim.fx.banners.clear()
	sim.txt.clear()
	for i in range(1, sim.P.size()):
		var o = sim.P[i]
		o.bot = false
		o.mx = 0.0
		o.my = 0.0
		o.fire = false
		o.stun = 99.0
		o.root = 99.0
		o.lock = 99.0
		o.seq = []
		o.seq_left = 0.0
		o.hp = o.maxhp * 0.7
		o.ghost_hp = o.hp
	var alvo = sim.P[1]
	alvo.x = cena.CENTRO.x - 20.0
	alvo.y = cena.CENTRO.y + 40.0
	alvo.f = PI
	for i in range(2, sim.P.size()):
		sim.P[i].x = cena.CENTRO.x + 420.0 + i * 160.0
		sim.P[i].y = cena.CENTRO.y - 260.0


func _rodar() -> void:
	var sim = null
	for i in range(1800):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			_apertar(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_numeros_combate: partida não começou")
		quit(1)
		return
	_preparar(sim)
	await _esperar(40)
	_preparar(sim)
	var alvo = sim.P[1]
	# seis fontes ao mesmo tempo: 60+70 da mesma fonte somam 130 na vaga central
	sim.ft(alvo, "60", Color.WHITE, 18, 1.4, {"fonte": "a:b"})
	sim.ft(alvo, "70", Color.WHITE, 18, 1.4, {"fonte": "a:b"})
	sim.ft(alvo, "85", Color.WHITE, 18, 1.4, {"fonte": "a:q"})
	sim.ft(alvo, "300!", Color(1, 0.82, 0.3), 23, 1.4, {"fonte": "a:r"})
	sim.ft(alvo, "459!", Color(1, 0.42, 0.12), 27, 1.4, {"fonte": "c:b", "critico": true})
	sim.ft(alvo, "+120", Color(0.5, 1, 0.6), 17, 1.4, {"fonte": "cura"})
	sim.ft(alvo, "64", Color.WHITE, 18, 1.4, {"fonte": "d:b"})
	sim.ft(alvo, "PARRY!", Color(1, 0.85, 0.3), 20, 1.4)
	print("numeros no alvo: ", sim.txt.size(), " ", sim.txt.map(func(tx): return tx["s"]))
	await _esperar(5)
	_salvar("numeros_grade_pop")
	await _esperar(22)
	_salvar("numeros_grade")
	# no jogador: dano comum vermelho, grande dourado e crítico
	_preparar(sim)
	var m = sim.P[0]
	sim.ft(m, "72", Color(1, 0.25, 0.3), 18, 1.4, {"fonte": "a:b"})
	sim.ft(m, "240!", Color(1, 0.82, 0.3), 22, 1.4, {"fonte": "a:q"})
	sim.ft(m, "318!", Color(1, 0.42, 0.12), 25, 1.4, {"fonte": "c:r", "critico": true})
	await _esperar(14)
	_salvar("numeros_jogador")
	quit(0)
