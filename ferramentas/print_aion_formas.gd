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
var inicio_ms := 0
var encerrado := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	rapido = args.has("rapido")
	inicio_ms = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "aion", "diff": 0, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


func _tempo() -> float:
	return float(Time.get_ticks_msec() - inicio_ms) / 1000.0


# Trava interna por relogio, checada a cada quadro no _process, sem depender
# de coroutine de timer: no render por software do CI cada quadro pode levar
# segundos e o timer da prova anterior nao encerrou antes do timeout externo.
# Falha alto em vez de pendurar o gate. Timeout externo segue como segunda trava.
func _process(_delta: float) -> bool:
	var limite := 210.0 if rapido else 300.0
	if not encerrado and _tempo() > limite:
		encerrado = true
		push_error("print_aion: prova nao encerrou em %.0f s" % limite)
		quit(1)
	return false


func _salvar(nome: String) -> void:
	# Mesmo padrao do prova_fluxo: frame_post_draw pode nao disparar no
	# render por software do CI e pendurar a prova ate o timeout.
	await process_frame
	await process_frame
	var erro := root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome, " t=%.1fs erro=%d" % [_tempo(), erro])
	if erro != OK:
		encerrado = true
		push_error("print_aion: falha ao salvar " + nome)
		quit(1)


func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame


# Espera por relogio, mesmo padrao do prova_fluxo e do prova_atlas_dojo:
# contar quadros no render por software do CI estoura o timeout, porque
# cada quadro da partida pode levar segundos.
func _esperar_tempo(segundos: float) -> void:
	await create_timer(segundos).timeout


func _rodar() -> void:
	var sim = null
	for i in range(240):
		await create_timer(0.5).timeout
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 4 == 0:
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
	print("classe do jogador: ", m.cls, " inimigo: ", foe.cls, " t=%.1fs" % _tempo())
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
	if rapido:
		await _esperar_tempo(0.6)
	else:
		await _esperar(15)
	m.fire = true
	if rapido:
		await _esperar_tempo(0.6)
	else:
		await _esperar(10)
	m.fire = false
	await _salvar("01_aion_tecelao_atirando_longe")
	# tecla C: vira Ponteiro do Ocaso (banner, maior e dourado)
	m.pf = true
	print("troca de forma pedida t=%.1fs" % _tempo())
	if rapido:
		await _esperar_tempo(1.2)
	else:
		for quadro in range(36):
			await process_frame
			if quadro % 3 == 0:
				await _salvar("gif_forma_%02d" % (quadro / 3))
	if rapido and int(m.aion_forma) != 1:
		encerrado = true
		push_error("print_aion: troca de forma nao aconteceu, forma=%s" % m.aion_forma)
		quit(1)
		return
	await _salvar("02_aion_ponteiro_do_ocaso")
	if rapido:
		encerrado = true
		print("print_aion rapido ok forma=", m.aion_forma, " t=%.1fs" % _tempo())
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
	encerrado = true
	quit(0)
