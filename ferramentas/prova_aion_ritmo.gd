extends SceneTree
## Prova visual do Aion novo em partida real, camera do jogo a 60 graus:
## idle, arranque, locomocao virando, parada, basico e Q do Tecelao,
## troca C, basico e Q do Ponteiro. Salva quadros numerados para montar GIF
## e prints nomeados. Uso:
## xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/prova_aion_ritmo.gd -- <pasta>

var cena
var out := "user://prova-aion-ritmo"
var quadro := 0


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


func _quadro_gif() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("gif_%02d.png" % quadro))
	quadro += 1


func _esperar(quadros: int, gravar := false) -> void:
	for i in range(quadros):
		await process_frame
		if gravar and i % 3 == 0:
			await _quadro_gif()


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
		push_error("prova_aion_ritmo: partida nao comecou")
		quit(1)
		return
	# zoom livre de prova, mesma camera de partida a 60 graus, so mais perto
	sim.adm_zoom_livre = true
	sim.view_zoom = 2.2
	sim.view_zoom_target = 2.2
	var m = sim.P[0]
	var foe = sim.P[1]
	foe.bot = false
	m.hp = m.maxhp
	foe.hp = foe.maxhp
	m.aion_forma = 0
	m.cd["f"] = 0.0
	m.lock = 0.0
	m.x = cena.CENTRO.x - 140.0
	m.y = cena.CENTRO.y
	foe.x = cena.CENTRO.x + 140.0
	foe.y = cena.CENTRO.y
	m.ax = foe.x
	m.ay = foe.y
	m.f = 0.0
	sim.fx.banners.clear()
	# idle
	await _esperar(12, true)
	await _salvar("01_aion_tecelao_idle_partida")
	# arranque e locomocao virando: direita, depois baixo, corpo inteiro vira
	m.mx = 1.0
	m.my = 0.0
	await _esperar(9, true)
	m.mx = 0.4
	m.my = 1.0
	m.ax = m.x + 200.0
	m.ay = m.y + 200.0
	await _esperar(9, true)
	# parada
	m.mx = 0.0
	m.my = 0.0
	await _esperar(12, true)
	await _salvar("02_aion_tecelao_parada_partida")
	# basico e Q do Tecelao, de longe
	m.x = cena.CENTRO.x - 120.0
	m.y = cena.CENTRO.y
	foe.x = cena.CENTRO.x + 120.0
	foe.y = cena.CENTRO.y
	m.ax = foe.x
	m.ay = foe.y
	m.f = 0.0
	m.cd["b"] = 0.0
	m.lock = 0.0
	m.fire = true
	await _esperar(8, true)
	m.fire = false
	await _salvar("03_aion_tecelao_basico_partida")
	await _esperar(12, true)
	m.cd["q"] = 0.0
	m.lock = 0.0
	m.pq = true
	await _esperar(10, true)
	await _salvar("04_aion_tecelao_q_partida")
	await _esperar(12, true)
	# troca C para Ponteiro
	m.cd["f"] = 0.0
	m.pf = true
	await _esperar(15, true)
	await _salvar("05_aion_ponteiro_partida")
	# locomocao do Ponteiro virando e parada
	m.mx = 1.0
	m.my = 0.3
	await _esperar(9, true)
	m.mx = 0.0
	m.my = 0.0
	await _esperar(9, true)
	# basico e Q do Ponteiro, corpo a corpo
	m.x = foe.x - 42.0
	m.y = foe.y
	m.ax = foe.x
	m.ay = foe.y
	m.f = 0.0
	m.cd["b"] = 0.0
	m.lock = 0.0
	m.fire = true
	await _esperar(8, true)
	m.fire = false
	await _salvar("06_aion_ponteiro_basico_partida")
	await _esperar(12, true)
	m.x = foe.x - 120.0
	m.cd["q"] = 0.0
	m.lock = 0.0
	m.pq = true
	await _esperar(10, true)
	await _salvar("07_aion_ponteiro_q_partida")
	await _esperar(12, true)
	print("prova_aion_ritmo ok quadros=", quadro, " forma=", m.aion_forma)
	quit(0)
