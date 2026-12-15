extends SceneTree
# Prova visual da limpeza: centro sem pilares e sem treco voando, cristal novo,
# partículas suaves, plateia com arquibancada e fora da zona sem seta.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_limpeza.gd -- <pasta>

var cena
var out := "user://prints-limpeza"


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
		push_error("print_limpeza: partida nao comecou")
		quit(1)
		return
	var m = sim.P[0]
	var foe = sim.P[1]
	foe.bot = false
	m.hp = m.maxhp
	foe.hp = foe.maxhp
	# centro: cristal facetado, partículas suaves, sem pilares bege, sem astrolábio
	m.x = cena.CENTRO.x - 150.0
	m.y = cena.CENTRO.y + 120.0
	foe.x = cena.CENTRO.x + 400.0
	foe.y = cena.CENTRO.y - 300.0
	await _esperar(25)
	for quadro in range(12):
		await _esperar(6)
		await _salvar("centro_gif_%02d" % quadro)
	await _salvar("centro")
	# troca de forma com C: banner diz a forma, personagem limpo sem texto grudado
	for quadro in range(12):
		if quadro == 2:
			var evc := InputEventKey.new()
			evc.keycode = KEY_C
			evc.physical_keycode = KEY_C
			evc.pressed = true
			root.push_input(evc)
		await _esperar(6)
		await _salvar("aion_troca_gif_%02d" % quadro)
	# canto oeste: plateia na arquibancada, chão de grama com caminho e bandeiras
	m.x = cena.CENTRO.x - 980.0
	m.y = cena.CENTRO.y
	await _esperar(25)
	await _salvar("plateia_oeste")
	m.x = cena.CENTRO.x
	m.y = cena.CENTRO.y - 980.0
	await _esperar(25)
	await _salvar("plateia_norte")
	# fora da zona: sem seta de direção, aviso e borda continuam
	sim.zone_k = 0.45
	sim.zone_to = 0.45
	sim.zone_anim = 1.0
	m.x = cena.CENTRO.x + 620.0
	m.y = cena.CENTRO.y + 200.0
	m.hp = m.maxhp
	await _esperar(20)
	for quadro in range(10):
		await _esperar(6)
		await _salvar("zona_gif_%02d" % quadro)
	await _salvar("fora_da_zona_sem_seta")
	quit()
