extends SceneTree
# PRINTS E GIFs da seleção de herói (sala em rede), do carregamento versus e do fim de partida,
# com DUAS cópias do jogo conversando pela rede de verdade (ENet em 127.0.0.1), no mesmo PC:
#
#   XDG_DATA_HOME=/tmp/pA godot --path . --resolution 1920x1080 -s res://ferramentas/print_selecao_versus_fim.gd -- --papel anfitriao --saida <pasta>
#   XDG_DATA_HOME=/tmp/pB godot --headless --path . -s res://ferramentas/print_selecao_versus_fim.gd -- --papel amigo
# (-- --idioma en grava as telas em inglês; o padrão é português)
#
# Anfitrião (desenha e grava): cria a sala 3x3, põe o amigo no time dele e aperta COMEÇAR.
#   Grava quadros (sel_q*.jpg) enquanto o amigo escolhe; quando o amigo confirma, salva o print da
#   seleção com o herói dele bloqueado; clica no mesmo herói (o anfitrião barra e mostra o aviso);
#   escolhe outro, confirma, grava o carregamento versus (print) e a partida começa.
#   Depois joga partidas 3x3 contra bots em velocidade alta até ter uma VITÓRIA e uma DERROTA
#   (números reais do boletim) e grava o fluxo fim de partida -> CONTINUAR -> estatísticas.
# Amigo (sem janela): entra na sala, olha alguns heróis devagar e confirma o Brom.

var papel := "anfitriao"
var saida := "user://prints-selecao"
var g
var fase := "inicio"
var t := 0.0
var t_fase := 0.0
var nq := {}            # prefixo -> número do próximo quadro
var ocupado := false
var resultados := {}    # vitoria/derrota/empate -> já gravado
var partidas := 0
var olhar_lista := ["arc", "mag", "dk", "war", "brom"]
var olhar_i := 0
var idioma := "pt"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--papel")
	if i >= 0 and i + 1 < a.size():
		papel = a[i + 1]
	var s := a.find("--saida")
	if s >= 0 and s + 1 < a.size():
		saida = a[s + 1]
	var li := a.find("--idioma")
	if li >= 0 and li + 1 < a.size():
		idioma = a[li + 1]
	DirAccess.make_dir_recursive_absolute(saida)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	g.settings["idioma"] = idioma
	load("res://interface/idioma.gd").definir(idioma)


func log_(s: String) -> void:
	print("[%s %.1fs] %s" % [papel, t, s])


func muda(f: String) -> void:
	fase = f
	t_fase = 0.0
	log_("fase " + f)


func entrar_hub(nome: String, icone: String) -> void:
	g.acc_name = nome
	g.f_name = nome
	g.go_hub()
	g.prof["equip"] = {"icone": icone}
	g.settings["idioma"] = idioma
	load("res://interface/idioma.gd").definir(idioma)
	g.lan_open = true


# ---------------------------------------------------------------- gravação
func _print(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida.path_join(nome + ".png"))
	log_("print " + nome)


func _quadro(prefixo: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	var n := int(nq.get(prefixo, 0))
	img.save_jpg(saida.path_join("%s_q%04d.jpg" % [prefixo, n]), 0.88)
	nq[prefixo] = n + 1


func _mouse(pos_tela: Vector2, clicar: bool) -> void:
	var pos: Vector2 = root.get_final_transform() * pos_tela
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	root.push_input(mm)
	if clicar:
		for apertar in [true, false]:
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = apertar
			mb.position = pos
			mb.global_position = pos
			root.push_input(mb)


# ---------------------------------------------------------------- laço
func _process(delta: float) -> bool:
	t += delta
	t_fase += delta
	if t > 600.0:
		log_("tempo esgotado na fase " + fase)
		return true
	if ocupado:
		return false
	if papel == "amigo":
		return amigo()
	anfitriao()
	return fase == "fim"


func amigo() -> bool:
	var net = g.net
	match fase:
		"inicio":
			if t_fase < 1.0:
				return false
			entrar_hub("Mika", "ico_heroi_arc")
			net.join("127.0.0.1")
			muda("espera_selecao")
		"espera_selecao":
			if g.state == "selecao" and not net.sel_estado.is_empty():
				muda("olhando")
		"olhando":
			# olha um herói por vez, devagar, para o anfitrião ver em tempo real
			if t_fase >= 1.1:
				t_fase = 0.0
				if olhar_i < olhar_lista.size():
					net.sel_olhar(olhar_lista[olhar_i])
					log_("olhando " + olhar_lista[olhar_i])
					olhar_i += 1
				else:
					net.sel_confirmar("brom")
					log_("confirmou brom")
					muda("esperando")
		"esperando":
			if g.state == "play":
				muda("jogando")
		"jogando":
			if net.role == "" or t_fase > 40.0:
				return true
	return false


func anfitriao() -> void:
	var net = g.net
	match fase:
		"inicio":
			if t_fase < 1.0:
				return
			entrar_hub("Christopher", "ico_heroi_mag")
			g.my_cls = "war"
			if net.host() != "":
				log_("não abriu a sala")
				muda("fim")
				return
			net.host_set_mode("3x3")
			muda("espera_amigo")
		"espera_amigo":
			if net.order.size() >= 2:
				var id: int = net.order[1]
				net.host_set_team(id, 0)
				muda("comecar")
		"comecar":
			if t_fase < 1.0:
				return
			net.start()
			muda("selecao")
		"selecao":
			ocupado = true
			await _quadro("sel")
			ocupado = false
			var amigo: int = net.order[1]
			if net.selecao != null and net.selecao.jogadores[amigo]["estado"] == "confirmado":
				# mais uns quadros mostrando o CONFIRMADO, depois o print inteiro
				for i in 8:
					ocupado = true
					await _quadro("sel")
				await _print("selecao_aliado_confirmado")
				ocupado = false
				muda("tenta_repetido")
		"tenta_repetido":
			ocupado = true
			var ts = g.tela_selecao
			_mouse(ts.alvos["heroi:brom"].get_center(), false)
			for i in 6:
				await _quadro("sel")
			_mouse(ts.alvos["heroi:brom"].get_center(), true)   # o servidor barra: Brom é do aliado
			for i in 14:
				await _quadro("sel")
			await _print("selecao_repetido_barrado")
			# escolhe a Lyra e confirma
			_mouse(ts.alvos["heroi:arc"].get_center(), true)
			for i in 8:
				await _quadro("sel")
			_mouse(ts.alvos["confirmar"].get_center(), true)
			for i in 4:
				await _quadro("sel")
			ocupado = false
			muda("versus")
		"versus":
			if g.state == "vs":
				ocupado = true
				for i in 6:
					await _quadro("vs")
				await _print("versus_carregando")
				for i in 20:
					await _quadro("vs")
				await _print("versus_pronto")
				ocupado = false
				muda("jogando_rede")
		"jogando_rede":
			if g.state == "play" and t_fase > 3.0:
				net.leave()
				muda("partida_local")
		"partida_local":
			if resultados.has("vitoria") and resultados.has("derrota") or partidas >= 10:
				muda("fim")
				return
			ocupado = true
			await _jogar_local()
			ocupado = false


## Uma partida 3x3 contra bots em velocidade alta (o "jogador" também é bot); grava o fim de partida.
func _jogar_local() -> void:
	partidas += 1
	g.mode = "3x3"
	g.modo3d = false
	g.diff = [0, 2, 1][partidas % 3]
	g.my_cls = ["arc", "brom", "ves", "war", "mag", "dk"][partidas % 6]
	g.foe_cls = []
	g.ally_cls = []
	g.auto_play = true
	g.begin()
	var n := 0
	while g.state == "vs" and n < 400:
		g.tick(1.0 / 30.0)
		n += 1
	if g.state == "vs":
		g.start_round()
	n = 0
	while g.state in ["play", "over"] and n < 40000:
		g.tick(1.0 / 30.0)
		n += 1
		if n % 3000 == 0:
			await process_frame
	g.auto_play = false
	if g.state != "fim":
		log_("partida %d terminou em %s" % [partidas, g.state])
		return
	var res: String = g.tela_fim.resultado()
	log_("partida %d: %s placar %s" % [partidas, res, str(g.tela_fim.placar())])
	if resultados.has(res):
		g.fim_continuar()
		g.go_hub()
		return
	resultados[res] = true
	for i in 30:
		await _quadro("fim_" + res)
	await _print("fim_" + res)
	if res == "vitoria":
		# GIF: fim de partida -> CONTINUAR -> estatísticas
		var r: Rect2 = g.tela_fim.alvos["continuar"]
		_mouse(r.get_center(), false)
		for i in 8:
			await _quadro("fim_" + res)
		_mouse(r.get_center(), true)
		for i in 40:
			await _quadro("fim_" + res)
		await _print("estatisticas_depois_continuar")
	else:
		g.fim_continuar()
	g.go_hub()
