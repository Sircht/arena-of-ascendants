extends SceneTree
# Prova visual dos rerolls do draft: abre a escolha de cartas, fotografa o
# contador 2/2, sorteia de novo duas vezes (1/2 e 0/2) e tenta uma terceira
# (não pode mudar). Uso (precisa de tela):
#   godot --path . --resolution 1280x720 -s res://ferramentas/print_reroll_cartas.gd -- relatorios/reroll

var cena
var out := "user://prints"
var frames := 0
var espera := 100   # espera a tela de carregamento sair antes da 1a foto
var passo := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _fotografar(nome: String, sim) -> void:
	var img := root.get_texture().get_image()
	var caminho := out.path_join(nome)
	img.save_png(caminho)
	print("print: ", caminho, " rerolls=", sim.card_rolls, "/", sim.card_rolls_max,
		" cartas=", sim.card_opts.map(func(c): return str(c.get("id", ""))))


func _process(_dt: float) -> bool:
	frames += 1
	var sim = cena.sim
	if frames > 6000:
		print("print_reroll_cartas: o draft não abriu")
		return true
	if not sim.card_open:
		return false
	sim.card_t = 0.0   # não deixa o tempo de escolha acabar durante a prova
	if espera > 0:
		espera -= 1
		return false
	match passo:
		0:
			_fotografar("reroll_1_contador_2_de_2.png", sim)
			sim.reroll_cards()
		1:
			_fotografar("reroll_2_contador_1_de_2.png", sim)
			sim.reroll_cards()
		2:
			_fotografar("reroll_3_contador_0_de_2.png", sim)
			sim.reroll_cards()   # terceiro pedido: tem que ser recusado
		3:
			_fotografar("reroll_4_terceiro_recusado.png", sim)
			return true
	passo += 1
	espera = 70   # deixa a animação das cartas novas terminar
	return false
