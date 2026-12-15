extends SceneTree
# Prova do dash no ESPAÇO: aperta ESPAÇO, grava quadros, zera a recarga e aperta
# SHIFT (alternativa mantida). Imprime a posição antes/depois de cada dash.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_dash_espaco.gd -- <pasta>

var cena
var out := "user://prints-dash-espaco"
var quadro := 0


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


func _tecla(tecla: Key, apertada: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = apertada
	root.push_input(ev)


func _apertar(tecla: Key) -> void:
	_tecla(tecla, true)
	_tecla(tecla, false)


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _gravar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame
		await RenderingServer.frame_post_draw
		if i % 3 == 0:
			_salvar("quadro_%03d.png" % quadro)
			quadro += 1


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
		push_error("print_dash_espaco: partida não começou")
		quit(1)
		return
	var m = sim.P[0]
	m.bot = false
	m.pname = "Saint"
	m.title = "ADM"
	sim.P[1].bot = false
	sim.P[1].x = cena.CENTRO.x + 620.0
	sim.P[1].y = cena.CENTRO.y + 360.0
	sim.P[1].mx = 0.0
	sim.P[1].my = 0.0
	sim.fx.banners.clear()
	m.x = cena.CENTRO.x - 260.0
	m.y = cena.CENTRO.y + 60.0
	m.cd["s"] = 0.0
	await _gravar(9)                 # parado, HUD mostra ESPAÇO
	_salvar("hud_espaco.png")
	_tecla(KEY_D, true)               # anda para a direita
	await _gravar(6)
	var antes := Vector2(m.x, m.y)
	_apertar(KEY_SPACE)               # dash no espaço
	await _gravar(21)
	print("DASH ESPACO: antes=", antes, " depois=", Vector2(m.x, m.y),
		" andou=", antes.distance_to(Vector2(m.x, m.y)), " recarga=", m.cd["s"])
	_tecla(KEY_D, false)
	await _gravar(6)
	m.cd["s"] = 0.0                   # prova o SHIFT sem esperar a recarga
	_tecla(KEY_D, true)
	await _gravar(6)
	antes = Vector2(m.x, m.y)
	_apertar(KEY_SHIFT)               # dash no Shift, alternativa mantida
	await _gravar(21)
	print("DASH SHIFT: antes=", antes, " depois=", Vector2(m.x, m.y),
		" andou=", antes.distance_to(Vector2(m.x, m.y)), " recarga=", m.cd["s"])
	_tecla(KEY_D, false)
	await _gravar(6)
	_salvar("fim.png")
	quit(0)
