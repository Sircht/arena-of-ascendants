extends SceneTree
# Tira prints de uma partida no mapa base 3D (câmera, fog, indicadores), sem jogar.
# Uso: godot --path . -s res://ferramentas/print_arena3d.gd -- <pasta> [heroi]
# Gera arena3d_1.png (logo depois do início), arena3d_2.png (mirando a skill Q) e
# arena3d_3.png (mais tarde, com bots se mexendo). Precisa de tela (não roda em --headless).

var cena
var out := "user://prints"
var frames := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var cls: String = args[1] if args.size() > 1 else "war"
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": cls,
		"diff": 1, "ffa_n": 8})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _process(_dt: float) -> bool:
	frames += 1
	var sim = cena.sim
	if frames in [40, 70, 100, 130]:
		# escolhe a primeira carta do draft (tecla 1) para a partida começar
		var ev := InputEventKey.new()
		ev.keycode = KEY_1
		ev.physical_keycode = KEY_1
		ev.pressed = true
		root.push_input(ev)
		var solta := ev.duplicate()
		solta.pressed = false
		root.push_input(solta)
	elif frames == 300:
		_salvar("arena3d_1.png")
		if sim.P.size() > 0:
			var p0 = sim.P[0]
			print("jogador em metros: ", (Vector2(p0.x, p0.y) - cena.CENTRO) / cena.PPM)
	elif frames == 310 and sim.P.size() > 0:
		# mira a skill Q para a direita (mostra o indicador de mira)
		var p = sim.P[0]
		p.ax = p.x + 220.0
		p.ay = p.y - 60.0
		p.aim = "q"
	elif frames == 320:
		_salvar("arena3d_2.png")
		if sim.P.size() > 0:
			sim.P[0].aim = ""
	elif frames == 700:
		_salvar("arena3d_3.png")
		return true
	return false
