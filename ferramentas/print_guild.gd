extends SceneTree
# PROVA DA GUILD com servidor de verdade: cria, convida, recebe convite e sai, e tira os prints.
# Quem liga o banco descartável e chama este arquivo é supabase/testes/provar_guild.py
# (endereço e acesso de teste chegam por variável de ambiente).

const CONTA := "Saint"
const GUILD := preload("res://nucleo/guild.gd")
var out := OS.get_environment("PROVA_SAIDA")
var api := OS.get_environment("PROVA_API")
var g
var falhas := 0


func _initialize() -> void:
	await process_frame
	await _hub()
	await _telas()
	print("FIM ", falhas)
	quit(falhas)


func _conferir(ok: bool, nome: String) -> void:
	print("OK     " if ok else "FALHA  ", nome)
	falhas += int(not ok)


func _print(nome: String) -> void:
	root.warp_mouse(Vector2(root.size) - Vector2.ONE)
	for i in range(10):
		await process_frame
	while g != null and g.UIH.MINI.carregando():
		await process_frame
	if g != null:
		g.hub_msg_t = 0.0
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))


func _esperar(pronto: Callable) -> void:
	var fim := Time.get_ticks_msec() + 15000
	while not pronto.call() and Time.get_ticks_msec() < fim:
		await process_frame


func _pronto() -> bool:
	return not GUILD.ocupado and GUILD.estado != "carregando"


# mesmo formato de nucleo/supabase_cliente.gd, apontando para o banco descartável
func _transporte(metodo: String, caminho: String, corpo: Dictionary, _aut: bool) -> Dictionary:
	if not caminho.begins_with("/rest/v1/rpc/guild_"):
		return {"codigo": 0, "dados": {}}
	var http := HTTPRequest.new()
	root.add_child(http)
	var cab := PackedStringArray(["Authorization: Bearer " + str(g.supabase.sessao["access_token"]), "Content-Type: application/json"])
	http.request(api + caminho.trim_prefix("/rest/v1"), cab, HTTPClient.METHOD_POST if metodo == "POST" else HTTPClient.METHOD_GET, "" if corpo.is_empty() else JSON.stringify(corpo))
	var r: Array = await http.request_completed
	http.queue_free()
	var js := JSON.new()
	return {"codigo": int(r[1]), "dados": js.data if js.parse(r[3].get_string_from_utf8()) == OK else {}}


func _hub() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(10):
		await process_frame
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	if not g.accounts.exists(CONTA):
		g.accounts.register(CONTA, "senha12345", "senha12345")
	g.acc_name = CONTA
	g.supabase.transporte = _transporte
	g.supabase.sessao = {"access_token": OS.get_environment("PROVA_JOGADOR"), "refresh_token": "", "user_id": OS.get_environment("PROVA_CONTA")}
	g.go_hub()
	var U = g.UIH
	var J = U.GUILD
	await _esperar(_pronto)
	await _print("1_rodape_sem_guild")
	U.click(g, U.JOGAR.rodape_rect(4).get_center())
	await _esperar(_pronto)
	_conferir(J.aberto and U.D.convites_guild() == 1, "janela abre com o convite recebido")
	U.CAMPOS.de(g, "guild_nome").text = "Arena of Ascendants"
	U.CAMPOS.de(g, "guild_tag").text = "aoa"
	await _print("2_criar")
	U.click(g, J.criar_rect().get_center())
	await _esperar(_pronto)
	_conferir(g.acc_guild == "AOA" and GUILD.cargo() == "lider", "guild criada, tag %s" % g.acc_guild)
	for nome in ["Nara", "Torin"]:
		U.CAMPOS.de(g, "guild_convite").text = nome
		U.click(g, J.convidar_rect().get_center())
		await _esperar(_pronto)
	_conferir(GUILD.dados["enviados"].size() == 2, "dois convites enviados")
	await _print("3_convites_enviados")
	# os outros jogadores entram pelo banco (quem chama põe os membros quando vê este arquivo)
	FileAccess.open(out.path_join("entrar"), FileAccess.WRITE).close()
	await _esperar(func(): return FileAccess.file_exists(out.path_join("entraram")))
	await GUILD.carregar(g)
	_conferir(GUILD.dados["membros"].size() == 12, "membros na lista: %d" % GUILD.dados["membros"].size())
	await _print("4_membros")
	g.UI.IDIOMA.definir("en")
	await _print("5_ingles")
	g.UI.IDIOMA.definir("pt")
	J.fechar(g)
	await _print("6_hub_com_tag")
	U.set_tab(g, "perfil")
	await _print("7_perfil")
	g.queue_free()
	g = null
	await process_frame


# loading e partida, com a tag que veio do servidor
func _telas() -> void:
	var cfg := {"mode": "ffa", "acc_name": CONTA, "f_name": CONTA, "acc_guild": "AOA", "acc_title": "", "my_cls": "war", "diff": 0, "ffa_n": 4,
		"foe_cls": ["atlas", "arc", "mag"], "bot_names": ["Nara", "Torin", "Mira"]}
	root.canvas_transform = Transform2D()
	var c = load("res://nucleo/carregamento_partida.gd").new()
	var t = load("res://interface/tela_versus.gd").new()
	root.add_child(t)
	t.abrir_carregando(cfg, {}, c)
	t.t = 5.0
	await _print("8_loading")
	t.queue_free()
	Engine.set_meta("arena3d_partida", cfg)
	var cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	await _esperar_estado(cena)
	_conferir(cena.sim.P[0].nome_tela() == "[AOA] Saint", "nome na partida: %s" % cena.sim.P[0].nome_tela())
	var sim = cena.sim
	for q in range(20):      # os quatro parados lado a lado; um rival com outra tag, os outros sem guild
		for i in range(sim.P.size()):
			var m = sim.P[i]
			m.bot = false
			m.x = cena.CENTRO.x - 210.0 + i * 140.0
			m.y = cena.CENTRO.y + 40.0
			m.vx = 0.0
			m.vy = 0.0
		sim.P[1].guild_tag = "LUA"
		sim.fx.banners.clear()
		await process_frame
	await _print("9_partida")
	cena.sim.force_board = true
	cena.sim.queue_redraw()
	await _print("10_placar")


func _esperar_estado(cena) -> void:
	var fim := Time.get_ticks_msec() + 120000
	var escolheu := false      # antes da primeira carta, os lutadores ainda têm nome de fábrica
	while Time.get_ticks_msec() < fim:
		await process_frame
		if cena.get("sim") == null or cena.sim.P.size() < 4:      # a cena ainda está montando
			continue
		if cena.sim.card_open:
			escolheu = true      # escolhe a primeira carta para a partida começar
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
			for i in range(15):
				await process_frame
		elif escolheu and cena.sim.state == "play":
			break
