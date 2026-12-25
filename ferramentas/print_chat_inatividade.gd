extends SceneTree
# Evidência: chat fechado some 100%, mensagem nova avisa em uma linha,
# Enter abre com foco e Esc fecha de novo. Partida a 75 graus, PT, 1920x1080.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_chat_inatividade.gd -- <pasta>

var cena
var out := "user://prints-chat-oculto-enter"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"my_cls": "war", "diff": 0, "ffa_n": 6, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


func _esperar(n: int) -> void:
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw


func _salvar(nome: String) -> void:
	var img := root.get_texture().get_image()
	var arq := "%s_%dx%d.png" % [nome, img.get_width(), img.get_height()]
	img.save_png(out.path_join(arq))
	print("print: ", out.path_join(arq))


func _tecla(codigo: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.physical_keycode = codigo
	ev.pressed = true
	root.push_input(ev)


func _rodar() -> void:
	var sim = null
	for i in 1800:
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			_tecla(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 6:
			break
	if sim == null or sim.P.size() < 6:
		push_error("print_chat_inatividade: partida não começou")
		quit(1)
		return
	var nomes := ["Christopher", "Mira", "Nara", "Caio", "Bia", "Leo"]
	var classes := ["war", "arc", "mag", "dk", "brom", "ves"]
	for i in sim.P.size():
		var m = sim.P[i]
		m.bot = false
		m.pname = nomes[i % nomes.size()]
		if i < classes.size():
			m.cls = classes[i]
		m.team = 0
		m.mx = 0.0
		m.my = 0.0
		m.fire = false
		m.stun = 99.0
		m.root = 99.0
		m.lock = 99.0
		m.pts = [12, 9, 7, 5, 3, 1][i % 6]
		m.hp = m.maxhp * [1.0, 0.72, 0.45, 0.88, 0.3, 0.6][i % 6]
	sim.rodada = 2
	sim.rodada_t = 20.0
	sim.fx.banners.clear()
	sim.settings["idioma"] = "pt"
	sim.UI.IDIOMA.definir("pt")
	sim.settings["chat_posicao"] = "esquerda"
	sim.net.chat_msgs = [
		{"id": 1, "c": "geral", "a": "Mira", "tm": 1, "x": "foco no centro", "t": 42.0},
		{"id": 2, "c": "equipe", "a": "Christopher", "tm": 0, "x": "cobre a ponte", "t": 48.0},
		{"id": 3, "c": "guild", "a": "Nara", "tm": 1, "x": "reunião da guild depois", "t": 52.0},
	]
	sim.chat_historico_visto = false
	sim.chat_ultimo_id = 0
	sim.chat_nao_lidas = {}
	sim.chat_tab = "geral"
	sim.close_chat()
	root.warp_mouse(Vector2(960, 120))
	await _esperar(12)
	_salvar("chat_fechado_100")
	# mensagem nova de jogador: só uma linha discreta, sem painel
	sim.net.chat_msgs.append({"id": 4, "c": "equipe", "a": "Mira", "tm": 0,
		"x": "cobre a ponte, eu entro depois", "t": 55.0})
	await _esperar(12)   # render por software é lento e o aviso dura 4 s
	_salvar("chat_aviso_mensagem_nova")
	# Enter abre o painel inteiro e pega o foco
	_tecla(KEY_ENTER)
	await _esperar(12)
	if not sim.chat_open or not sim.le_chat.visible or not sim.le_chat.has_focus():
		push_error("print_chat_inatividade: Enter não abriu com foco")
		quit(1)
		return
	_salvar("chat_enter_aberto_foco")
	sim.le_chat.release_focus()
	sim.chat_ultima_atividade = Time.get_ticks_msec() / 1000.0 - 999.0
	root.warp_mouse(Vector2(960, 120))
	await _esperar(25)
	_salvar("chat_sumiu_inatividade")
	sim.net.chat_msgs.append({"nome": "Prova", "cor": Color(0.6, 0.9, 1.0), "texto": "reapareci ao receber mensagem", "canal": "geral"})
	load("res://interface/ui_chat.gd").tocar(sim)
	await _esperar(25)
	_salvar("chat_reapareceu_mensagem")
	root.warp_mouse(Vector2(200, 700))
	await _esperar(25)
	_salvar("chat_cursor_lobby_sobre_painel")
	print("cursor_sobre_chat=", Input.get_current_cursor_shape())
	sim.close_chat()
	# Esc fecha tudo de novo
	_tecla(KEY_ESCAPE)
	await _esperar(12)
	if sim.chat_open or sim.le_chat.visible or sim.chat_config_open:
		push_error("print_chat_inatividade: Esc não fechou tudo")
		quit(1)
		return
	_salvar("chat_esc_fechado_100")
	sim.settings.erase("chat_posicao")
	quit(0)
