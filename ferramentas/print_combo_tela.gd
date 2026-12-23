extends SceneTree
# Prova visual do combo na tela durante a luta: contador, marcos, combo que cai e combo secreto de cartas.
# Os golpes passam pelo dano de verdade (sim.dmg), nada é desenhado à mão aqui.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_combo_tela.gd -- <pasta>

const CARTAS := preload("res://nucleo/cartas.gd")
var cena
var out := "user://prints-combo"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Jogador", "f_name": "Jogador",
		"acc_title": "", "my_cls": "war", "diff": 0, "ffa_n": 2})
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


# n golpes seguidos do jogador no alvo, com a vida reposta para ninguém cair
func _bater(sim, m, foe, n: int) -> void:
	for i in range(n):
		foe.hp = foe.maxhp
		foe.inv = 0.0
		m.inv = 1.0   # o adversário não corta o combo no meio da prova
		sim.dmg(foe, 40.0, m, {"src": "b"})
		await _esperar(2)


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
		push_error("print_combo_tela: partida não começou")
		quit(1)
		return
	var m = sim.P[0]
	var foe = sim.P[1]
	foe.bot = false
	m.hp = m.maxhp
	m.x = cena.CENTRO.x - 60.0
	m.y = cena.CENTRO.y
	foe.x = cena.CENTRO.x + 60.0
	foe.y = cena.CENTRO.y
	await _esperar(30)
	sim.fx.banners.clear()
	sim.fx.pontos_hud.clear()
	await _bater(sim, m, foe, 3)
	await _salvar("1_tres_golpes")
	await _bater(sim, m, foe, 7)
	await _esperar(3)
	await _salvar("2_dez_golpes")
	print("combo: ", sim.combo_n)
	m.inv = 0.0
	sim.dmg(m, 40.0, foe, {"src": "b"})
	await _esperar(3)
	await _salvar("3_combo_caiu")
	sim.fx.banners.clear()
	m.cards = (sim.CARD_COMBOS[0]["cartas"] as Array).duplicate()
	CARTAS.anunciar_combos(sim, m, [])
	await _esperar(8)
	await _salvar("4_combo_secreto")
	quit(0)
