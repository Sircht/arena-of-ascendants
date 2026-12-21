extends SceneTree
# Prova visual das duas formas do Aion e do Passo Anterior: Tecelão atirando
# de longe, tecla C, Ponteiro corpo a corpo, relógio dourado no chão mostrando
# onde ele estava há 3 s e o Shift voltando exatamente para o relógio.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_aion_formas.gd -- <pasta> [rapido]
# Modo rapido, usado no gate e na release: salva so os prints 01 e 02 das
# duas formas e encerra logo depois do segundo, sem rodar o Passo Anterior.
# Sem rapido, roda a prova completa local com relogio e Shift.

var cena
var out := "user://prints-aion"
var rapido := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	rapido = args.has("rapido")
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "aion", "diff": 0, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_vigia()
	_rodar()


# Trava interna: se algum await travar, falha alto em vez de pendurar o
# gate ate o timeout do comando. O timeout externo continua como segunda trava.
func _vigia() -> void:
	await create_timer(170.0).timeout
	push_error("print_aion: prova nao encerrou em 170 s")
	quit(1)


func _salvar(nome: String) -> void:
	# Mesmo padrao do prova_fluxo: frame_post_draw pode nao disparar no
	# render por software do CI e pendurar a prova ate o timeout.
	await process_frame
	await process_frame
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
		push_error("print_aion: partida nao comecou")
		quit(1)
		return
	var m = sim.P[0]
	var foe = sim.P[1]
	print("classe do jogador: ", m.cls, " inimigo: ", foe.cls)
	foe.bot = false
	m.hp = m.maxhp
	foe.hp = foe.maxhp
	# Tecelão das Eras: básico projétil de longe (inimigo a 200 px = 8,3 m)
	m.x = cena.CENTRO.x - 100.0
	m.y = cena.CENTRO.y
	foe.x = cena.CENTRO.x + 100.0
	foe.y = cena.CENTRO.y
	m.ax = foe.x
	m.ay = foe.y
	m.f = 0.0
	sim.fx.banners.clear()
	m.aion_forma = 0
	m.cd["f"] = 0.0
	m.lock = 0.0
	await _esperar(15)
	m.fire = true
	await _esperar(10)
	m.fire = false
	await _salvar("01_aion_tecelao_atirando_longe")
	# tecla C: vira Ponteiro do Ocaso (banner, maior e dourado)
	m.pf = true
	for quadro in range(36):
		await process_frame
		if not rapido and quadro % 3 == 0:
			await _salvar("gif_forma_%02d" % (quadro / 3))
	await _salvar("02_aion_ponteiro_do_ocaso")
	if rapido:
		print("print_aion rapido ok forma=", m.aion_forma)
		quit(0)
		return
	# Ponteiro corpo a corpo: espada curta no inimigo colado
	m.x = foe.x - 40.0
	m.y = foe.y
	m.ax = foe.x
	m.ay = foe.y
	m.f = 0.0
	m.cd["b"] = 0.0
	m.lock = 0.0
	m.fire = true
	await _esperar(6)
	m.fire = false
	await _salvar("03_aion_ponteiro_espada_perto")
	# Passo Anterior: anda para a frente e o relógio fica para trás no chão
	m.aion_forma = 0
	m.set_meta("aion_historico", [])
	m.x = cena.CENTRO.x - 120.0
	m.y = cena.CENTRO.y
	foe.x = cena.CENTRO.x + 160.0
	foe.y = cena.CENTRO.y
	await _esperar(10)
	m.mx = 1.0
	m.my = 0.0
	m.ax = m.x + 300.0
	m.ay = m.y
	await _esperar(210)   # cerca de 3,5 s andando: o relógio mostra 3 s atrás
	m.mx = 0.0
	await _esperar(5)
	await _salvar("04_aion_relogio_no_chao")
	print("antes do shift: ", m.x, " relogio: ", m.aion_marcador_x)
	m.cd["s"] = 0.0
	m.lock = 0.0
	m.ps = true
	await _esperar(8)
	await _salvar("05_aion_voltou_para_o_relogio")
	print("depois do shift: ", m.x)
	print("forma final: ", m.aion_forma)
	quit(0)
