extends SceneTree
# Evidência do chat com abas no lobby LAN e na partida.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_chat_abas.gd -- <pasta>
# Repetir em 1920x1080. Vídeo: --write-movie arquivo.avi --fixed-fps 30 antes do -s.

var cena
var out := "user://prints-chat-abas"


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


func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame
	await RenderingServer.frame_post_draw


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	var arquivo := "%s_%dx%d.png" % [nome, img.get_width(), img.get_height()]
	img.save_png(out.path_join(arquivo))
	print("print: ", out.path_join(arquivo))


func _semear(sim) -> void:
	sim.net.chat_msgs = [
		{"id": 1, "c": "sistema", "a": "", "tm": -1, "x": "Ana entrou na sala.", "t": 1.0},
		{"id": 2, "c": "geral", "a": "Ana", "tm": 0, "x": "boa, bora começar?", "t": 2.0},
		{"id": 3, "c": "geral", "a": "Saint", "tm": 0, "x": "bora, foco no centro", "t": 3.0},
		{"id": 4, "c": "equipe", "a": "Ana", "tm": 0, "x": "vou pela esquerda, cobre a ponte", "t": 4.0},
		{"id": 5, "c": "equipe", "a": "Saint", "tm": 0, "x": "fechado, guardo a ult", "t": 5.0},
		{"id": 6, "c": "sussurro", "a": "Bia", "tm": 1, "x": "depois me chama para o 3x3", "t": 6.0, "alvo": "Saint"},
		{"id": 7, "c": "sistema", "a": "", "tm": -1, "x": "A zona vai fechar.", "t": 7.0},
		{"id": 8, "c": "combate", "a": "", "tm": -1, "x": "Saint abateu Caio.", "t": 8.0},
		{"id": 9, "c": "combate", "a": "", "tm": -1, "x": "Bia caiu para a zona.", "t": 9.0},
	]
	sim.chat_ultimo_id = 0
	sim.chat_nao_lidas = {}
	sim.chat_alvo = "Bia"


func _rodar() -> void:
	var sim = null
	for i in range(1800):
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
		push_error("print_chat_abas: partida não começou")
		quit(1)
		return
	var m = sim.P[0]
	m.bot = false
	m.pname = "Saint"
	m.title = "ADM"
	m.x = cena.CENTRO.x - 120.0
	m.y = cena.CENTRO.y + 80.0
	m.ax = m.x + 220.0
	m.ay = m.y - 60.0
	m.f = -0.25
	cena.cam_alvo = cena._mundo(m.x, m.y)
	sim.fx.banners.clear()
	for i in range(1, sim.P.size()):
		var o = sim.P[i]
		o.bot = false
		o.mx = 0.0
		o.my = 0.0
		o.fire = false
		o.stun = 99.0
		o.root = 99.0
		o.x = cena.CENTRO.x + 150.0 + i * 95.0
		o.y = cena.CENTRO.y - 40.0 + i * 55.0
	_semear(sim)
	for canal in ["geral", "equipe", "sussurro", "sistema", "combate"]:
		sim.open_chat(canal)
		if canal == "equipe":
			sim.le_chat.text = "cobre a ponte, eu entro depois"
		elif canal == "sussurro":
			sim.le_chat.text = "/w Bia fechado"
		await _esperar(18)
		_salvar("chat_partida_" + canal)
	sim.close_chat()
	cena._partida_do_menu = false
	# Lobby LAN com a mesma interface, jogadores e aba de equipe aberta.
	sim.state = "hub"
	sim.hub_tab = "jogar"
	sim.lan_open = true
	sim.net.role = "host"
	sim.net.players = {
		1: {"n": "Saint", "cls": "war", "team": 0, "lv": 12},
		2: {"n": "Ana", "cls": "arc", "team": 0, "lv": 10},
		3: {"n": "Bia", "cls": "mag", "team": 1, "lv": 11},
		4: {"n": "Caio", "cls": "brom", "team": 1, "lv": 9},
	}
	sim.net.order = [1, 2, 3, 4]
	sim.net.lobby_mode = "3x3"
	sim.open_chat("equipe")
	sim.le_chat.text = "/e plano fechado para o round"
	await _esperar(22)
	_salvar("chat_lobby_equipe")
	sim.open_chat("geral")
	await _esperar(18)
	_salvar("chat_lobby_geral")
	quit(0)
