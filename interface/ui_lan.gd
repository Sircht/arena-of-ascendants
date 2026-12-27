extends RefCounted
# SALA PERSONALIZADA (aba JOGAR -> CONTRA JOGADORES): criar com nome e senha, entrar pela
# lista, código ou IP, formato livre por cor (setinhas nas pontas do cartão giram
# a cor e o nome escrito no meio diz o time, mesma cor mesma equipe, sem bolinhas),
# bots por vaga, pronto de todos e chat.
# Regra e rede em rede/net.gd + rede/sala_personalizada.gd. Herói só se escolhe depois
# que o dono inicia (seleção), nunca dentro da sala.

const GUILD := preload("res://nucleo/guild.gd")
const UI := preload("res://interface/ui.gd")
const C := preload("res://interface/hub/componentes.gd")   # mesmas peças das abas do hub
const SALA := preload("res://rede/sala_personalizada.gd")
const PONTOS := preload("res://nucleo/pontos_partida.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const DIM := Color(0.66, 0.64, 0.7)
const TEAM_COL := [Color(0.45, 0.7, 1.0), Color(1.0, 0.45, 0.4)]
const VERDE := Color(0.4, 0.9, 0.5)
const P := Rect2(36, 34, 888, 532)
const SALAS_MAX := 4
static var mover_peer := 0
static var config_aberta := false   # abinha de configuracoes da sala, fechada por padrao


static func open(g, _host_now: bool) -> void:
	g.lan_open = true
	g.sfx.play("click")


static func close(g) -> void:
	g.lan_open = false
	for k in ["lan_nome", "lan_senha_criar", "lan_ip", "lan_senha_entrar", "lan_chat"]:
		if g.city.has(k) and is_instance_valid(g.city[k]):
			g.city[k].visible = false
			g.city[k].release_focus()
	g.sfx.play("click", -4.0)


static func le(g, k: String) -> LineEdit:
	if g.city.has(k) and is_instance_valid(g.city[k]):
		return g.city[k]
	var e := LineEdit.new()
	g.style_le(e, 14, true)
	e.visible = false
	match k:
		"lan_nome":
			e.max_length = 32
			e.placeholder_text = "Nome da sala"
			e.text = "Sala de " + (g.acc_name if g.acc_name != "" else "Jogador")
			e.text_submitted.connect(func(_t): do_host(g))
		"lan_senha_criar":
			e.max_length = 24
			e.secret = true
			e.placeholder_text = "Senha (opcional)"
			e.text_submitted.connect(func(_t): do_host(g))
		"lan_ip":
			e.max_length = 64
			e.placeholder_text = "Código da sala ou IP do dono"
			e.text = str(g.settings.get("lan_ip", ""))
			e.text_submitted.connect(func(_t): do_join(g))
		"lan_senha_entrar":
			e.max_length = 24
			e.secret = true
			e.placeholder_text = "Senha da sala (se tiver)"
			e.text_submitted.connect(func(_t): do_join(g))
		"lan_chat":
			e.max_length = 120
			e.placeholder_text = "Conversar na sala... (ENTER envia)"
			e.keep_editing_on_text_submit = true   # manda uma e já escreve a próxima, sem clicar de novo
			e.text_submitted.connect(func(t):
				g.net.send_chat(t)
				e.text = "")
	g.ui_layer.add_child(e)
	g.city[k] = e
	return e


static func sync_inputs(g) -> void:
	var show: bool = g.state == "hub" and g.lan_open and not g.pause_open
	var na_sala: bool = g.net.role != "" and not g.net.players.is_empty()
	var criar := show and not na_sala
	for k in ["lan_nome", "lan_senha_criar", "lan_ip", "lan_senha_entrar"]:
		if g.city.has(k) or criar:
			le(g, k).visible = criar
	if criar:
		le(g, "lan_nome").position = Vector2(P.position.x + 28, P.position.y + 116)
		le(g, "lan_nome").size = Vector2(400, 32)
		le(g, "lan_senha_criar").position = Vector2(P.position.x + 28, P.position.y + 158)
		le(g, "lan_senha_criar").size = Vector2(400, 32)
		le(g, "lan_ip").position = Vector2(P.position.x + 460, P.position.y + 116)
		le(g, "lan_ip").size = Vector2(400, 32)
		le(g, "lan_senha_entrar").position = Vector2(P.position.x + 460, P.position.y + 158)
		le(g, "lan_senha_entrar").size = Vector2(400, 32)
	if g.city.has("lan_chat") or (show and na_sala):
		var chat := le(g, "lan_chat")
		chat.visible = show and na_sala
		chat.position = Vector2(P.position.x + 196, P.position.y + 452)
		chat.size = Vector2(424, 26)
	if g.net.descoberta != null:
		if criar:
			g.net.descoberta.manter_busca(g.get_process_delta_time())
		elif g.net.descoberta.procurando:
			g.net.descoberta.parar_busca()


static func do_host(g) -> void:
	var err: String = g.net.host(le(g, "lan_nome").text, le(g, "lan_senha_criar").text)
	if err != "":
		g.net.say_status(err)
	g.sfx.play("lockin")


static func entrar_sala(g, s: Dictionary) -> void:
	var motivo := pode_entrar(g, s)
	if motivo != "":
		g.net.say_status("Não dá para entrar nessa sala: %s." % motivo)
		g.sfx.play("click", -4.0)
		return
	if bool(s.get("tem_senha", false)) and le(g, "lan_senha_entrar").text == "":
		le(g, "lan_ip").text = str(s.get("codigo", s.get("ip", "")))
		le(g, "lan_senha_entrar").grab_focus()
		g.net.say_status("Essa sala tem senha. Digite a senha e clique em ENTRAR.")
		return
	var err: String = g.net.join(str(s["ip"]), le(g, "lan_senha_entrar").text)
	if err != "":
		g.net.say_status(err)
	g.sfx.play("lockin")


static func do_join(g) -> void:
	var alvo := le(g, "lan_ip").text.strip_edges()
	var ip := alvo
	if not alvo.is_valid_ip_address():
		# código de convite: procura na lista de salas descobertas
		ip = ""
		for s in g.net.descoberta.lista():
			if str(s.get("codigo", "")).to_upper() == alvo.to_upper():
				ip = str(s["ip"])
				break
		if ip == "":
			g.net.say_status("Código não encontrado na rede. Confira o código ou use o IP do dono.")
			g.sfx.play("click", -4.0)
			return
	var err: String = g.net.join(ip, le(g, "lan_senha_entrar").text)
	if err != "":
		g.net.say_status(err)
	else:
		g.settings["lan_ip"] = alvo
		le(g, "lan_ip").release_focus()
	g.sfx.play("click")


# ---------------------------------------------------------------- retângulos
static func close_rect() -> Rect2:
	return Rect2(P.end.x - 34.0, P.position.y + 8.0, 26.0, 26.0)


static func host_btn() -> Rect2:
	return Rect2(P.position.x + 28, P.position.y + 202, 400, 42)


static func join_btn() -> Rect2:
	return Rect2(P.position.x + 460, P.position.y + 202, 400, 42)


static func refresh_btn() -> Rect2:
	return Rect2(P.end.x - 148, P.position.y + 262, 120, 26)


static func sala_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 28, P.position.y + 296 + i * 34, P.size.x - 56, 30)


# Sala nova (disposição aprovada em 15/12/2026): código à esquerda, cartões grandes
# no centro, configurações à direita, chat embaixo dos cartões. Cores próprias azul
# royal, dourado e carmesim, vindas de data/sala_personalizada.json (visual).
static var _artes := {}
static var arrastando_slider := false
static var arrastando_meta := false


static func cor_visual(chave: String, reserva: Color) -> Color:
	var v: Array = SALA.dados().get("visual", {}).get(chave, [])
	if v.size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]))
	return reserva


static func copiar_rect() -> Rect2:
	return Rect2(P.position.x + 16, P.position.y + 108, 160, 30)


static func publica_rect() -> Rect2:
	return Rect2(P.position.x + 16, P.position.y + 152, 160, 30)


# coluna esquerda, embaixo do IP: eventos ligáveis e cores dos times
static func evento_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 16, P.position.y + 252 + i * 34, 160, 30)


static func cor_rect(team: int, _i: int = 0) -> Rect2:
	return Rect2(P.position.x + 16, P.position.y + 386 + team * 38, 160, 30)


# Setinhas da cor de cada equipe nas configurações: esquerda volta, direita avança.
static func cor_time_seta_rect(team: int, lado: int) -> Rect2:
	var r := cor_rect(team)
	var largura := seta_cor_largura() + 4.0
	var x := r.position.x if lado < 0 else r.end.x - largura
	return Rect2(x, r.position.y, largura, r.size.y)


static func leave_btn() -> Rect2:
	return Rect2(P.position.x + 16, P.position.y + 476, 160, 40)


# Grade dos cartões pela capacidade total da sala (2 a 10 vagas).
static func grade(capacidade: int) -> Vector2i:
	if capacidade <= 2:
		return Vector2i(2, 1)
	if capacidade <= 4:
		return Vector2i(2, 2)
	if capacidade <= 6:
		return Vector2i(3, 2)
	if capacidade <= 9:
		return Vector2i(3, 3)
	return Vector2i(5, 2)


static func slot_rect(vaga: int, capacidade: int) -> Rect2:
	var g2 := grade(capacidade)
	var largura := (440.0 - float(g2.x - 1) * 8.0) / float(g2.x)
	var altura := minf(160.0, (328.0 - float(g2.y - 1) * 8.0) / float(g2.y))
	var col := vaga % g2.x
	var lin := vaga / g2.x
	return Rect2(P.position.x + 188 + col * (largura + 8.0),
		P.position.y + 48 + lin * (altura + 8.0), largura, altura)


# Setinhas nas pontas do cabeçalho do cartão: clicar gira a cor da vaga
# para a anterior ou a próxima, dando a volta no fim da paleta. Tamanho
# editável em data/sala_personalizada.json (seta_cor).
static func seta_cor_largura() -> float:
	return float(SALA.dados().get("seta_cor", {}).get("largura", 16.0))


static func seta_cor_rect(vaga: int, capacidade: int, lado: int) -> Rect2:
	var r := slot_rect(vaga, capacidade)
	var largura := seta_cor_largura()
	var x := r.position.x if lado < 0 else r.end.x - largura
	return Rect2(x, r.position.y, largura, 22.0)


# Devolve -1 (seta da esquerda), 1 (seta da direita) ou 0 (fora das setas).
static func seta_cor_no_ponto(vaga: int, capacidade: int, mp: Vector2) -> int:
	if seta_cor_rect(vaga, capacidade, -1).has_point(mp):
		return -1
	if seta_cor_rect(vaga, capacidade, 1).has_point(mp):
		return 1
	return 0


# Nome escrito do time da vaga, entre as setinhas, vindo de nomes_cores
# em data/sala_personalizada.json, na mesma ordem de cores_equipe.
static func nome_cor_vaga(cor: int) -> String:
	var nomes: Array = SALA.dados().get("nomes_cores", [])
	if cor >= 0 and cor < nomes.size():
		return str(nomes[cor])
	return "Time %d" % (cor + 1)


static func config_btn() -> Rect2:
	return Rect2(P.position.x + 640, P.position.y + 8, 200, 30)


static func painel_dir() -> Rect2:
	return Rect2(P.position.x + 640, P.position.y + 48, 232, 468)


static func mapa_rect() -> Rect2:
	var r := painel_dir()
	return Rect2(r.position.x + 10, r.position.y + 10, r.size.x - 20, 44)


static func slider_rect() -> Rect2:
	var r := painel_dir()
	return Rect2(r.position.x + 18, r.position.y + 84, r.size.x - 68, 18)


static func mode_rect(i: int) -> Rect2:
	var r := painel_dir()
	return Rect2(r.position.x + 10 + i * 72, r.position.y + 122, 69, 28)


# toggles do painel direito: 0 troca livre, 1 exibir, 2 aleatórios, 3 sem bots
static func toggle_rect(i: int) -> Rect2:
	var r := painel_dir()
	return Rect2(r.position.x + 10, r.position.y + 162 + i * 34, r.size.x - 20, 30)


static func preset_rect() -> Rect2:
	var r := painel_dir()
	return Rect2(r.position.x + 10, r.position.y + 306, r.size.x - 20, 30)


static func meta_slider_rect() -> Rect2:
	var r := painel_dir()
	return Rect2(r.position.x + 18, r.position.y + 360, r.size.x - 84, 18)


static func ready_btn() -> Rect2:
	return Rect2(P.position.x + 188, P.position.y + 476, 214, 40)


static func start_btn() -> Rect2:
	return Rect2(P.position.x + 414, P.position.y + 476, 214, 40)


static func my_id(g) -> int:
	return g.multiplayer.get_unique_id() if g.net.role != "" else 0


static func nome_modo(m: String) -> String:
	# modo da descoberta: formato pelas cores ocupadas, ex.: 3x3x3
	if m == "ascensao":
		return "ASCENSÃO"
	if m == "runas":
		return "RUNAS"
	if m == "caos":
		return "CAOS"
	return m


static func pode_entrar(g, s: Dictionary) -> String:
	if str(s["v"]) != str(g.net.VERSION):
		return "versão diferente"
	if bool(s["partida"]):
		return "em partida"
	if int(s["max"]) > 0 and int(s["jog"]) >= int(s["max"]):
		return "cheia"
	return ""


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0, 0, 0, 0.55))
	C.painel(g, P, true)
	C.botao_icone(g, close_rect(), "fechar", mp)
	var net = g.net
	if net.role == "" or net.players.is_empty():
		draw_start(g, mp)
	else:
		draw_room(g, mp)
	if net.status_t > 0.0:
		var a := minf(1.0, net.status_t * 2.0)
		var r := Rect2(P.position.x + 60.0, P.end.y + 6.0, P.size.x - 120.0, 22.0)
		g.draw_rect(r, Color(0, 0, 0, 0.85 * a))
		UI.text(g, net.status, Vector2(r.position.x, r.position.y + 16.0), 12, Color(1, 0.9, 0.6, a), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)


static func draw_start(g, mp: Vector2) -> void:
	UI.text_serif(g, "PARTIDA PERSONALIZADA", Vector2(P.position.x, P.position.y + 38), 24, GOLD, HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
	UI.text(g, "Mesma rede (LAN) ou pela internet com Radmin VPN, Hamachi ou ZeroTier", Vector2(P.position.x, P.position.y + 62), 12, DIM, HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
	UI.section(g, "CRIAR SALA", Vector2(P.position.x + 28, P.position.y + 100), 15)
	UI.section(g, "ENTRAR NUMA SALA", Vector2(P.position.x + 460, P.position.y + 100), 15)
	C.botao(g, host_btn(), "CRIAR SALA", mp, "principal", true, 17)
	C.botao(g, join_btn(), "ENTRAR", mp, "comum", g.net.role == "", 17)
	UI.text(g, "Você escolhe modo, capacidade, cores das equipes, mapa, bots e draft dentro da sala.", Vector2(P.position.x + 28, P.position.y + 264), 11, DIM)
	draw_salas(g, mp)
	var y := P.end.y - 58
	var steps := [
		"Quem cria manda o código da sala para os amigos. Sala com senha pede a senha ao entrar.",
		"Não achou pelo código? Use o IP do dono (Radmin costuma ser 26.x.x.x). Firewall: libere UDP 7777 a 7779."]
	for i in range(steps.size()):
		UI.text(g, steps[i], Vector2(P.position.x + 28, y + i * 18), 11, Color(0.88, 0.86, 0.82))


static func draw_salas(g, mp: Vector2) -> void:
	var d = g.net.descoberta
	UI.section(g, "SALAS NA REDE (LAN / RADMIN)", Vector2(P.position.x + 28, P.position.y + 284), 13, 420.0)
	C.botao(g, refresh_btn(), "ATUALIZAR", mp)
	var salas: Array = d.lista() if d != null else []
	if salas.is_empty():
		var r0 := sala_rect(0)
		g.draw_rect(Rect2(r0.position, Vector2(r0.size.x, 64)), Color(0, 0, 0, 0.25))
		var pontos := ".".repeat(1 + (Time.get_ticks_msec() / 400) % 3)
		UI.text(g, UI.IDIOMA.t("Procurando salas") + pontos + " " + UI.IDIOMA.t("(nenhuma ainda)"), Vector2(r0.position.x, r0.position.y + 26), 13, DIM, HORIZONTAL_ALIGNMENT_CENTER, r0.size.x)
		UI.text(g, "Se o amigo já criou a sala e ela não aparece, use o código ou o IP dele acima.", Vector2(r0.position.x, r0.position.y + 48), 11, DIM, HORIZONTAL_ALIGNMENT_CENTER, r0.size.x)
		return
	for i in range(mini(salas.size(), SALAS_MAX)):
		var s: Dictionary = salas[i]
		var r := sala_rect(i)
		var ok := pode_entrar(g, s) == ""
		var hover := r.has_point(mp) and ok
		g.draw_rect(r, Color(0.25, 0.2, 0.12, 0.9) if hover else Color(0, 0, 0, 0.35))
		g.draw_rect(r, GOLD if hover else Color(0.4, 0.34, 0.26), false, 1.0)
		var c := Color(0.95, 0.92, 0.85) if ok else DIM
		var yy := r.position.y + 20
		if bool(s.get("tem_senha", false)):
			UI.simbolo(g, "cadeado", Vector2(r.position.x + 16, yy - 5), 15.0)
		UI.text(g, str(s["n"]), Vector2(r.position.x + (28 if bool(s.get("tem_senha", false)) else 10), yy), 14, c, HORIZONTAL_ALIGNMENT_LEFT, 250, true)
		UI.text(g, str(s.get("codigo", "")), Vector2(r.position.x + 268, yy), 12, GOLD if ok else DIM, HORIZONTAL_ALIGNMENT_LEFT, 80, true)
		UI.text(g, nome_modo(str(s["modo"])), Vector2(r.position.x + 356, yy), 12, c, HORIZONTAL_ALIGNMENT_LEFT, 130, true)
		UI.text(g, str(s["mapa"]).capitalize(), Vector2(r.position.x + 494, yy), 12, c, HORIZONTAL_ALIGNMENT_LEFT, 130, true)
		UI.text(g, "%d/%d" % [int(s["jog"]), int(s["max"])], Vector2(r.position.x + 632, yy), 12, c, HORIZONTAL_ALIGNMENT_LEFT, 54)
		var ping := int(s["ping"])
		var pc := Color(0.5, 0.9, 0.5) if ping >= 0 and ping < 80 else (Color(1.0, 0.85, 0.4) if ping < 160 else Color(1.0, 0.5, 0.4))
		UI.text(g, ("%d ms" % ping) if ping >= 0 else "-- ms", Vector2(r.position.x + 690, yy), 12, pc if ping >= 0 else DIM, HORIZONTAL_ALIGNMENT_LEFT, 62)
		var motivo := pode_entrar(g, s)
		UI.text(g, "ENTRAR" if motivo == "" else UI.IDIOMA.t(motivo), Vector2(r.end.x - 96, yy), 12, GOLD if ok else Color(1.0, 0.6, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, 88, true)
	if salas.size() > SALAS_MAX:
		UI.text(g, "+%d sala(s)" % (salas.size() - SALAS_MAX), Vector2(P.position.x + 28, sala_rect(SALAS_MAX).position.y + 12), 11, DIM)


static func mapa_rotulo(g) -> String:
	var cfg: Dictionary = g.net.sala_cfg
	if str(cfg.get("modo", "")) == "ascensao":
		return "Arena dos Anéis"
	if str(cfg.get("modo", "")) == "runas":
		return "Ilhas Partidas"
	var mapa := str(cfg.get("mapa", ""))
	return "Mapa: Padrão" if mapa == "" else "Mapa: " + mapa.capitalize()


static func draw_room(g, mp: Vector2) -> void:
	var net = g.net
	var cfg: Dictionary = net.sala_cfg
	var dono: bool = net.role == "host"
	var capacidade := SALA.capacidade_limpa(cfg.get("capacidade", 2))
	UI.text_serif(g, str(cfg.get("nome", "Sala personalizada")).to_upper(), Vector2(P.position.x + 16, P.position.y + 32), 20, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 560, true)
	# coluna esquerda: código grande, copiar, pública ou privada, sair
	UI.text(g, "CÓDIGO DA SALA", Vector2(P.position.x + 16, P.position.y + 64), 11, DIM)
	UI.text_serif(g, str(cfg.get("codigo", "")), Vector2(P.position.x + 16, P.position.y + 100), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 170)
	C.botao(g, copiar_rect(), "COPIAR CONVITE", mp)
	var publica := bool(cfg.get("publica", true))
	draw_toggle(g, publica_rect(), "SALA PÚBLICA" if publica else "SALA PRIVADA", publica, mp if dono else Vector2(-99, -99))
	var info := ""
	if dono:
		var ips: Array = net.my_ips()
		info = "IP: " + (str(ips[0][0]) if not ips.is_empty() else "nenhum")
		if not publica:
			info += "\nPrivada não aparece na lista. Amigo entra pelo IP."
	else:
		info = "Dono: " + str(net.players.get(1, {}).get("n", "?"))
	UI.text(g, info, Vector2(P.position.x + 16, P.position.y + 206), 11, Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_LEFT, 164)
	if config_aberta:
		draw_eventos_cores(g, mp)
	C.botao(g, leave_btn(), "FECHAR A SALA" if dono else "SAIR", mp, "comum", true, 15)
	# cartões na cor da equipe de cada vaga, setinhas e nome do time no topo
	for vaga in range(net.sala_vagas.size()):
		draw_vaga(g, mp, vaga, capacidade)
	draw_chat(g)
	if config_aberta:
		draw_painel_dir(g, mp)
	else:
		draw_resumo_config(g, mp)
	C.botao(g, config_btn(), "FECHAR CONFIGURAÇÕES" if config_aberta else "CONFIGURAÇÕES", mp, "comum", true, 13)
	# pronto e começar, começar só com todos prontos
	var me := my_id(g)
	var meu_pronto: bool = bool(net.players.get(me, {}).get("pronto", false))
	C.botao(g, ready_btn(), "PRONTO" if meu_pronto else "DAR PRONTO", mp, "principal", true, 16)
	var motivo: String = net.can_start()
	if dono:
		C.botao(g, start_btn(), "REVANCHE" if net.partidas_na_sala > 0 else "COMEÇAR", mp, "principal", motivo == "", 16)
	else:
		C.botao(g, start_btn(), "COMEÇAR", mp, "principal", false, 16)
	if motivo != "":
		UI.text(g, motivo, Vector2(P.position.x + 188, P.position.y + 528), 11, Color(1, 0.7, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 440, true)
	elif not dono:
		UI.text(g, "Todos prontos. Esperando o dono começar...", Vector2(P.position.x + 188, P.position.y + 528), 11, VERDE, HORIZONTAL_ALIGNMENT_CENTER, 440, true)


static func draw_resumo_config(g, _mp: Vector2) -> void:
	var cfg: Dictionary = g.net.sala_cfg
	var r := Rect2(P.position.x + 640, P.position.y + 96, 232, 150)
	g.draw_rect(r, Color(0.04, 0.05, 0.1, 0.72))
	g.draw_rect(r, Color(GOLD, 0.45), false, 1.0)
	var linhas := [mapa_rotulo(g), "Modo: " + nome_modo(str(cfg.get("modo", "ascensao"))), "Vagas: %d" % SALA.capacidade_limpa(cfg.get("capacidade", 2)), "Meta: %d pontos" % (int(g.RUNAS.n("pontos_iniciais", 150)) if str(cfg.get("modo", "")) == "runas" else int(cfg.get("meta_pontos", 1300))), "Equipes: %s x %s" % [SALA.nome_cor_time(cfg, 0), SALA.nome_cor_time(cfg, 1)]]
	for i in range(linhas.size()):
		UI.text(g, linhas[i], Vector2(r.position.x + 14, r.position.y + 30 + i * 24), 12, Color.WHITE if i == 0 else Color(0.85, 0.86, 0.92), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, i == 0)


# Eventos da partida e cor de cada time. Só o dono muda; convidado vê o estado
# que o anfitrião mandou (sala_cfg). Opções de cor em data/sala_personalizada.json.
static func draw_eventos_cores(g, mp: Vector2) -> void:
	var net = g.net
	var cfg: Dictionary = net.sala_cfg
	var dono: bool = net.role == "host"
	var mp_op: Vector2 = mp if dono else Vector2(-99, -99)
	UI.text(g, "EVENTOS DA PARTIDA", Vector2(P.position.x + 16, P.position.y + 244), 10, GOLD)
	var rotulos := [["meteoro", "METEOROS"], ["bau", "BAÚ DE CARTAS"], ["buffs", "BUFFS DO MAPA"]]
	for i in range(rotulos.size()):
		draw_toggle(g, evento_rect(i), rotulos[i][1], SALA.evento_ligado(cfg, rotulos[i][0]), mp_op)
	UI.text(g, "COR DE CADA EQUIPE", Vector2(P.position.x + 16, P.position.y + 378), 10, GOLD)
	for team in range(2):
		var r := cor_rect(team)
		g.draw_rect(r, Color(0.1, 0.12, 0.2, 0.95))
		g.draw_rect(r, GOLD if r.has_point(mp_op) else Color(0.35, 0.32, 0.4), false, 1.0)
		# setinhas nas pontas e nome escrito da cor e do time no meio, sem bolinha
		for lado in [-1, 1]:
			var sr := cor_time_seta_rect(team, lado)
			var centro_seta := sr.get_center()
			var cor_seta := GOLD if sr.has_point(mp_op) else Color(1, 1, 1, 0.9)
			var ponta := centro_seta + Vector2(4.0 * float(lado), 0)
			var base_a := centro_seta + Vector2(-3.0 * float(lado), -6.0)
			var base_b := centro_seta + Vector2(-3.0 * float(lado), 6.0)
			g.draw_polyline(PackedVector2Array([base_a, ponta, base_b]), cor_seta, 2.4, true)
		UI.text(g, "TIME %d · %s" % [team + 1, SALA.nome_cor_time(cfg, team).to_upper()], Vector2(r.position.x + 20, r.get_center().y + 4), 11, SALA.cor_time(cfg, team).lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 40, true)


# Slider bonito da sala: trilho arredondado com sombra, preenchimento dourado
# com brilho, marcas dos valores e botão gema que cresce no hover e no arrasto.
static func draw_slider(g, r: Rect2, frac: float, mp: Vector2, marcas: Array, arrastando: bool) -> void:
	frac = clampf(frac, 0.0, 1.0)
	var cy := r.get_center().y
	var hover := r.grow(7).has_point(mp) or arrastando
	# trilho: sombra, fundo escuro e borda fina
	g.draw_line(Vector2(r.position.x, cy + 2), Vector2(r.end.x, cy + 2), Color(0, 0, 0, 0.55), 9.0, true)
	g.draw_line(Vector2(r.position.x, cy), Vector2(r.end.x, cy), Color(0.13, 0.14, 0.2), 8.0, true)
	g.draw_line(Vector2(r.position.x, cy), Vector2(r.end.x, cy), Color(0.4, 0.36, 0.3), 8.0, true)
	g.draw_line(Vector2(r.position.x + 1, cy), Vector2(r.end.x - 1, cy), Color(0.1, 0.11, 0.17), 6.0, true)
	# preenchimento dourado com brilho na metade de cima
	var fim := r.position.x + r.size.x * frac
	if fim > r.position.x + 2.0:
		g.draw_line(Vector2(r.position.x, cy), Vector2(fim, cy), Color(0.85, 0.55, 0.16), 6.0, true)
		g.draw_line(Vector2(r.position.x, cy - 1.5), Vector2(fim, cy - 1.5), Color(1.0, 0.82, 0.42), 2.5, true)
	# marcas dos valores que o slider aceita
	for m in marcas:
		var mx := r.position.x + r.size.x * clampf(float(m), 0.0, 1.0)
		g.draw_circle(Vector2(mx, cy), 3.2, Color(0.75, 0.72, 0.68))
		g.draw_circle(Vector2(mx, cy), 1.6, Color(0.2, 0.2, 0.26))
	# botão gema: losango dourado com núcleo claro e anel
	var raio := 11.0 if hover else 9.0
	var c := Vector2(fim, cy)
	g.draw_circle(c + Vector2(0, 2), raio * 0.85, Color(0, 0, 0, 0.5))
	var gema := PackedVector2Array([c + Vector2(0, -raio), c + Vector2(raio * 0.78, 0), c + Vector2(0, raio), c + Vector2(-raio * 0.78, 0)])
	g.draw_colored_polygon(gema, Color(0.98, 0.72, 0.25))
	var dentro := PackedVector2Array([c + Vector2(0, -raio * 0.55), c + Vector2(raio * 0.42, 0), c + Vector2(0, raio * 0.55), c + Vector2(-raio * 0.42, 0)])
	g.draw_colored_polygon(dentro, Color(1.0, 0.92, 0.65))
	g.draw_polyline(PackedVector2Array([gema[0], gema[1], gema[2], gema[3], gema[0]]), Color(0.45, 0.28, 0.08), 1.5, true)


static func draw_toggle(g, r: Rect2, rotulo: String, ligado: bool, mp: Vector2) -> void:
	var hover := r.has_point(mp)
	g.draw_rect(r, Color(0.1, 0.12, 0.2, 0.95) if not hover else Color(0.14, 0.17, 0.28, 0.95))
	g.draw_rect(r, GOLD if hover else Color(0.35, 0.32, 0.4), false, 1.0)
	var trilho := Rect2(r.position.x + 8, r.get_center().y - 8, 34, 16)
	g.draw_rect(trilho, cor_visual("dourado", GOLD) if ligado else Color(0.3, 0.3, 0.36))
	var cx := trilho.end.x - 8 if ligado else trilho.position.x + 8
	g.draw_circle(Vector2(cx, trilho.get_center().y), 6.5, Color.WHITE)
	UI.text(g, rotulo, Vector2(r.position.x + 50, r.get_center().y + 4), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 54, true)


static func draw_painel_dir(g, mp: Vector2) -> void:
	var net = g.net
	var cfg: Dictionary = net.sala_cfg
	var dono: bool = net.role == "host"
	var mp_op: Vector2 = mp if dono else Vector2(-99, -99)
	var r := painel_dir()
	g.draw_rect(r, Color(0.04, 0.05, 0.1, 0.92))
	g.draw_rect(r, cor_visual("azul_royal", Color(0.08, 0.22, 0.62)), false, 1.5)
	# mapa
	var mr := mapa_rect()
	g.draw_rect(mr, Color(0.08, 0.1, 0.18, 0.95))
	g.draw_rect(mr, GOLD if mr.has_point(mp_op) else Color(0.35, 0.32, 0.4), false, 1.0)
	UI.text(g, mapa_rotulo(g), Vector2(mr.position.x + 10, mr.position.y + 20), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, mr.size.x - 20, true)
	UI.text(g, "clique para trocar" if dono and str(cfg.get("modo", "")) == "caos" else "mapa da partida", Vector2(mr.position.x + 10, mr.position.y + 37), 10, DIM)
	# capacidade total da sala com slider (2 a 10 vagas, formato livre por cor)
	var capacidade := SALA.capacidade_limpa(cfg.get("capacidade", 2))
	UI.text(g, "CAPACIDADE DA SALA", Vector2(r.position.x + 10, r.position.y + 74), 10, DIM)
	var sr := slider_rect()
	if dono and arrastando_slider:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			slider_para_capacidade(g, mp.x)
		else:
			arrastando_slider = false
	var frac := float(capacidade - 2) / 8.0
	draw_slider(g, sr, frac, mp_op, [0.0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875, 1.0], dono and arrastando_slider)
	UI.text(g, str(capacidade), Vector2(sr.end.x + 14, sr.get_center().y + 6), 16, Color.WHITE)
	# modo, o formato vem das cores dos cartões
	C.botao(g, mode_rect(0), "ASCENSÃO", mp_op, "em_uso" if str(cfg.get("modo", "")) == "ascensao" else "comum", true, 10)
	C.botao(g, mode_rect(1), "CAOS", mp_op, "em_uso" if str(cfg.get("modo", "")) == "caos" else "comum", true, 10)
	C.botao(g, mode_rect(2), "RUNAS", mp_op, "em_uso" if str(cfg.get("modo", "")) == "runas" else "comum", true, 10)
	# toggles
	draw_toggle(g, toggle_rect(0), "MUDANÇA DE EQUIPE LIVRE", bool(cfg.get("troca_livre", true)), mp_op)
	draw_toggle(g, toggle_rect(1), "EXIBIR PERSONAGENS", bool(cfg.get("exibir_personagens", true)), mp_op)
	draw_toggle(g, toggle_rect(2), "PERSONAGENS ALEATÓRIOS", not bool(cfg.get("draft", true)), mp_op)
	draw_toggle(g, toggle_rect(3), "SEM BOTS", bool(cfg.get("sem_bots", false)), mp_op)
	# preset
	var pr := preset_rect()
	g.draw_rect(pr, Color(0.08, 0.1, 0.18, 0.95))
	g.draw_rect(pr, GOLD if pr.has_point(mp_op) else Color(0.35, 0.32, 0.4), false, 1.0)
	UI.text(g, "PRESET: " + SALA.rotulo_preset(str(cfg.get("preset", "padrao"))), Vector2(pr.position.x + 10, pr.get_center().y + 4), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 36, true)
	g.draw_colored_polygon(PackedVector2Array([Vector2(pr.end.x - 22, pr.get_center().y - 4), Vector2(pr.end.x - 10, pr.get_center().y - 4), Vector2(pr.end.x - 16, pr.get_center().y + 5)]), GOLD)
	# meta de pontos com slider (só o dono muda)
	if str(cfg.get("modo", "")) == "runas":
		# pontos fixos do modo (data/runas.json): sem slider
		UI.text(g, "META DE PONTOS", Vector2(r.position.x + 10, r.position.y + 352), 10, GOLD)
		UI.text(g, "Zere os %d pontos do rival" % int(g.RUNAS.n("pontos_iniciais", 150)), Vector2(r.position.x + 10, r.position.y + 372), 13, Color.WHITE)
	else:
		var meta_atual := int(cfg.get("meta_pontos", 1300))
		UI.text(g, "META DE PONTOS", Vector2(r.position.x + 10, r.position.y + 352), 10, GOLD)
		var msr := meta_slider_rect()
		if dono and arrastando_meta:
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				slider_para_meta(g, mp.x)
			else:
				arrastando_meta = false
		var mfrac := clampf(float(meta_atual - PONTOS.valor("meta_minima", 500)) / float(maxi(1, PONTOS.valor("meta_maxima", 3000) - PONTOS.valor("meta_minima", 500))), 0.0, 1.0)
		draw_slider(g, msr, mfrac, mp_op, [0.0, 0.25, 0.5, 0.75, 1.0], dono and arrastando_meta)
		UI.text(g, str(meta_atual), Vector2(msr.end.x + 10, msr.get_center().y + 5), 13, Color.WHITE)
	# resumo das configurações
	var linhas: Array = SALA.resumo(cfg, net.sala_vagas)
	for i in range(mini(linhas.size(), 5)):
		UI.text(g, str(linhas[i]), Vector2(r.position.x + 10, r.position.y + 394 + i * 13), 10, Color(0.82, 0.8, 0.78), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, true)


static func slider_para_capacidade(g, x: float) -> void:
	var sr := slider_rect()
	var frac := clampf((x - sr.position.x) / sr.size.x, 0.0, 1.0)
	var capacidade := 2 + int(round(frac * 8.0))
	if capacidade != SALA.capacidade_limpa(g.net.sala_cfg.get("capacidade", 2)):
		_cfg_erro(g, g.net.host_set_cfg({"capacidade": capacidade}))


static func slider_para_meta(g, x: float) -> void:
	var msr := meta_slider_rect()
	var mfrac := clampf((x - msr.position.x) / msr.size.x, 0.0, 1.0)
	var meta := PONTOS.meta_limpa(PONTOS.valor("meta_minima", 500) + mfrac * float(PONTOS.valor("meta_maxima", 3000) - PONTOS.valor("meta_minima", 500)))
	if meta != int(g.net.sala_cfg.get("meta_pontos", 1300)):
		_cfg_erro(g, g.net.host_set_cfg({"meta_pontos": meta}))


static func draw_arte_cartao(g, r: Rect2, jog: Dictionary, cor_time: Color) -> void:
	# card do jogador: heroi ainda nao foi escolhido, nada de arte de personagem
	g.draw_rect(r, cor_visual("fundo_cartao", Color(0.05, 0.06, 0.11)))
	g.draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), cor_time)
	var lado := minf(72.0, minf(r.size.x - 24.0, r.size.y - 14.0))
	if str(jog.get("moldura", "")) != "":   # a moldura passa do espaço da foto: cabe inteira no cartão
		lado = minf(lado, (minf(r.size.x, r.size.y) - 8.0) / 1.32)
	var av := Rect2(r.get_center() - Vector2(lado, lado) * 0.5, Vector2(lado, lado))
	UI.avatar_moldura(g, str(jog.get("icone", "")), "", av, str(jog.get("moldura", "")))


static func draw_vaga(g, mp: Vector2, vaga: int, capacidade: int) -> void:
	var net = g.net
	var v: Dictionary = net.sala_vagas[vaga]
	var cor := SALA.cor_da_vaga(net.sala_vagas, vaga)
	var r := slot_rect(vaga, capacidade)
	var dono: bool = net.role == "host"
	var me := my_id(g)
	var cor_time: Color = SALA.cor_equipe(cor)
	var tipo := str(v.get("tipo", "vazia"))
	# cabeçalho na cor da equipe: setinhas giram a cor e o nome escrito no
	# meio diz o time, mesma cor mesma equipe, sem bolinhas
	var cab := Rect2(r.position, Vector2(r.size.x, 22))
	g.draw_rect(cab, Color(cor_time.r * 0.35, cor_time.g * 0.35, cor_time.b * 0.35, 0.98))
	var pode_pintar: bool = dono or (tipo == "humano" and int(v.get("peer", 0)) == me)
	# setinhas de girar a cor, douradas no hover de quem pode pintar
	var tamanho_seta := float(SALA.dados().get("seta_cor", {}).get("tamanho", 7.0))
	for lado in [-1, 1]:
		var sr := seta_cor_rect(vaga, capacidade, lado)
		var centro_seta := sr.get_center()
		var cor_seta := Color(1, 1, 1, 0.35)
		if pode_pintar:
			cor_seta = GOLD if sr.has_point(mp) else Color(1, 1, 1, 0.9)
		var ponta := centro_seta + Vector2(tamanho_seta * 0.55 * float(lado), 0)
		var base_a := centro_seta + Vector2(-tamanho_seta * 0.45 * float(lado), -tamanho_seta * 0.75)
		var base_b := centro_seta + Vector2(-tamanho_seta * 0.45 * float(lado), tamanho_seta * 0.75)
		g.draw_polyline(PackedVector2Array([base_a, ponta, base_b]), Color(0, 0, 0, 0.65), 4.5, true)
		g.draw_polyline(PackedVector2Array([base_a, ponta, base_b]), cor_seta, 2.6, true)
	var rotulo_time := "TIME " + nome_cor_vaga(cor).to_upper()
	var fonte_time := 11 if r.size.x >= 120.0 else 9
	UI.text(g, rotulo_time, Vector2(r.position.x + seta_cor_largura(), r.position.y + 15), fonte_time, cor_time.lerp(Color.WHITE, 0.55), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - seta_cor_largura() * 2.0, true)
	var arte := Rect2(r.position.x, r.position.y + 22, r.size.x, maxf(18.0, r.size.y - 78.0))
	var rodape := Rect2(r.position.x, r.end.y - 56, r.size.x, 56)
	g.draw_rect(rodape, Color(0.07, 0.07, 0.12, 0.97))
	g.draw_rect(r, cor_time, false, 2.0)
	if tipo == "vazia":
		g.draw_rect(arte, Color(0.04, 0.05, 0.09, 0.9))
		UI.text(g, "+", Vector2(arte.position.x, arte.get_center().y + 16), 40, Color(0.75, 0.75, 0.8), HORIZONTAL_ALIGNMENT_CENTER, arte.size.x, true)
		UI.text(g, "CONVIDAR AMIGO", Vector2(rodape.position.x, rodape.position.y + 18), 11, DIM, HORIZONTAL_ALIGNMENT_CENTER, rodape.size.x, true)
		var bw := (r.size.x - 18) * 0.5
		if dono and not bool(net.sala_cfg.get("sem_bots", false)):
			C.botao(g, Rect2(r.position.x + 6, rodape.position.y + 32, bw, 20), "+ BOT", mp)
			C.botao(g, Rect2(r.position.x + 12 + bw, rodape.position.y + 32, bw, 20), "MOVER EU" if mover_peer == 0 else "MOVER AQUI", mp)
		elif SALA.vaga_do_peer(net.sala_vagas, me) != vaga:
			C.botao(g, Rect2(r.position.x + 6, rodape.position.y + 32, r.size.x - 12, 20), "MUDAR PARA CÁ", mp)
		return
	if tipo == "bot":
		draw_arte_cartao(g, arte, {}, cor_time)
		UI.simbolo(g, "robo", Vector2(rodape.position.x + 14, rodape.position.y + 12), 16.0)
		UI.text(g, str(v.get("nome_bot", "Bot")), Vector2(rodape.position.x + 26, rodape.position.y + 17), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, rodape.size.x - 34, true)
		UI.text(g, "Bot · pronto", Vector2(rodape.position.x + 8, rodape.position.y + 29), 10, VERDE)
		if dono:
			var dif := clampi(int(v.get("dif", 1)), 0, 2)
			var bw2 := (r.size.x - 18) * 0.5
			C.botao(g, Rect2(r.position.x + 6, rodape.position.y + 22, bw2, 22), g.DIFF_NAMES[dif], mp, "em_uso" if dif == 2 else "comum", true, 11)
			C.botao(g, Rect2(r.position.x + 12 + bw2, rodape.position.y + 22, bw2, 22), "REMOVER", mp)
		return
	var peer := int(v.get("peer", 0))
	var jog: Dictionary = net.players.get(peer, {})
	draw_arte_cartao(g, arte, jog, cor_time)
	# selo líder ou pronto sobre a arte
	var selo := "LÍDER" if peer == 1 else ("PRONTO" if bool(jog.get("pronto", false)) else "")
	if selo != "":
		var sr2 := Rect2(r.get_center().x - 34, arte.end.y - 11, 68, 18)
		g.draw_rect(sr2, cor_time)
		UI.text(g, selo, Vector2(sr2.position.x, sr2.position.y + 14), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sr2.size.x, true)
	var guild := str(jog.get("guild", ""))
	var nome := GUILD.nome(guild, str(jog.get("n", "?"))) + (" (você)" if peer == me else "")
	UI.text(g, nome, Vector2(rodape.position.x + 8, rodape.position.y + 17), 13, cor_time.lerp(Color.WHITE, 0.35), HORIZONTAL_ALIGNMENT_LEFT, rodape.size.x - 16, true)
	var pronto: bool = bool(jog.get("pronto", false))
	UI.text(g, ("PRONTO" if pronto else "aguardando pronto") + "  ·  nv %d" % int(jog.get("lv", 1)) + (("  ·  <%s>" % str(jog["title"])) if str(jog.get("title", "")) != "" else ""),
		Vector2(rodape.position.x + 8, rodape.position.y + 29), 10, VERDE if pronto else Color(1, 0.75, 0.45), HORIZONTAL_ALIGNMENT_LEFT, rodape.size.x - 16, true)
	if dono and peer != 1:
		var bw3 := (r.size.x - 18) * 0.5
		C.botao(g, Rect2(r.position.x + 6, rodape.position.y + 34, bw3, 20), "MOVER" if mover_peer != peer else "MOVER...", mp)
		C.botao(g, Rect2(r.position.x + 12 + bw3, rodape.position.y + 34, bw3, 20), "EXPULSAR", mp)


static func draw_chat(g) -> void:
	var r := Rect2(P.position.x + 188, P.position.y + 384, 440, 84)
	g.draw_rect(r, Color(0, 0, 0, 0.35))
	g.draw_rect(r, Color(0.4, 0.34, 0.26), false, 1.0)
	var linhas: Array = g.net.chat_log.slice(-3)
	for i in range(linhas.size()):
		var quem := str(linhas[i][0])
		var txt := (quem + ": " if quem != "" else "") + str(linhas[i][1])
		UI.text(g, txt, Vector2(r.position.x + 10, r.position.y + 18 + i * 16), 11, Color(0.9, 0.88, 0.84), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, true)


# ---------------------------------------------------------------- cliques
static func click(g, mp: Vector2) -> void:
	var net = g.net
	if close_rect().has_point(mp) or not P.has_point(mp):
		close(g)
		return
	if net.role == "" or net.players.is_empty():
		if host_btn().has_point(mp):
			do_host(g)
		elif join_btn().has_point(mp) and net.role == "":
			do_join(g)
		elif refresh_btn().has_point(mp) and net.role == "":
			net.descoberta.salas.clear()
			net.descoberta.atualizar(le(g, "lan_ip").text)
			g.sfx.play("click")
		elif net.role == "":
			var salas: Array = net.descoberta.lista()
			for i in range(mini(salas.size(), SALAS_MAX)):
				if sala_rect(i).has_point(mp):
					entrar_sala(g, salas[i])
					return
		return
	var cfg: Dictionary = net.sala_cfg
	var dono: bool = net.role == "host"
	if config_btn().has_point(mp):
		config_aberta = not config_aberta
		g.sfx.play("click")
		return
	if copiar_rect().has_point(mp):
		var ips: Array = net.my_ips()
		var convite := "Arena of Ascendants, sala %s, código %s" % [str(cfg.get("nome", "")), str(cfg.get("codigo", ""))]
		if dono and not ips.is_empty():
			convite += ", IP " + str(ips[0][0])
		DisplayServer.clipboard_set(convite)
		net.say_status("Convite copiado. Cole para o amigo.")
		g.sfx.play("click")
		return
	if dono and publica_rect().has_point(mp):
		_cfg_erro(g, net.host_set_cfg({"publica": not bool(cfg.get("publica", true))}))
		return
	if dono and config_aberta:
		if slider_rect().grow(6).has_point(mp):
			arrastando_slider = true
			slider_para_capacidade(g, mp.x)
			return
		for i in range(3):
			if mode_rect(i).has_point(mp):
				_cfg_erro(g, net.host_set_cfg({"modo": ["ascensao", "caos", "runas"][i]}))
				return
		if mapa_rect().has_point(mp) and str(cfg.get("modo", "")) == "caos":
			var opcoes: Array = [""] + g.list_maps()
			var atual := opcoes.find(str(cfg.get("mapa", "")))
			_cfg_erro(g, net.host_set_cfg({"mapa": opcoes[posmod(atual + 1, opcoes.size())]}))
			return
		if toggle_rect(0).has_point(mp):
			_cfg_erro(g, net.host_set_cfg({"troca_livre": not bool(cfg.get("troca_livre", true))}))
			return
		if toggle_rect(1).has_point(mp):
			_cfg_erro(g, net.host_set_cfg({"exibir_personagens": not bool(cfg.get("exibir_personagens", true))}))
			return
		if toggle_rect(2).has_point(mp):
			_cfg_erro(g, net.host_set_cfg({"draft": not bool(cfg.get("draft", true))}))
			return
		if toggle_rect(3).has_point(mp):
			_cfg_erro(g, net.host_set_cfg({"sem_bots": not bool(cfg.get("sem_bots", false))}))
			return
		if str(cfg.get("modo", "")) != "runas" and meta_slider_rect().grow(6).has_point(mp):
			arrastando_meta = true
			slider_para_meta(g, mp.x)
			return
		for i in range(3):
			if evento_rect(i).has_point(mp):
				var chave: String = ["meteoro", "bau", "buffs"][i]
				var eventos := SALA.limpar_eventos(cfg.get("eventos", {}))
				eventos[chave] = not bool(eventos[chave])
				_cfg_erro(g, net.host_set_cfg({"eventos": eventos}))
				return
		var opcoes: Array = SALA.dados().get("cores_time", [])
		for team in range(2):
			var giro_time := 0
			if cor_time_seta_rect(team, -1).has_point(mp):
				giro_time = -1
			elif cor_time_seta_rect(team, 1).has_point(mp):
				giro_time = 1
			if giro_time != 0 and not opcoes.is_empty():
				var cores := SALA.limpar_cores(cfg.get("cores_time", ["azul", "vermelho"]))
				var atual := 0
				for i in range(opcoes.size()):
					if str(opcoes[i].get("id", "")) == str(cores[team]):
						atual = i
				for passo in range(1, opcoes.size() + 1):
					var cand: String = str(opcoes[posmod(atual + giro_time * passo, opcoes.size())].get("id", ""))
					if cand != str(cores[1 - team]):
						cores[team] = cand
						break
				_cfg_erro(g, net.host_set_cfg({"cores_time": cores}))
				return
		if preset_rect().has_point(mp):
			var nomes: Array = SALA.dados().get("presets", {}).keys()
			var atual := nomes.find(str(cfg.get("preset", "padrao")))
			_cfg_erro(g, net.host_set_cfg(SALA.mudancas_preset(str(nomes[posmod(atual + 1, nomes.size())]))))
			return
	var capacidade := SALA.capacidade_limpa(cfg.get("capacidade", 2))
	for vaga in range(net.sala_vagas.size()):
		var r := slot_rect(vaga, capacidade)
		if not r.has_point(mp):
			continue
		var v: Dictionary = net.sala_vagas[vaga]
		var tipo := str(v.get("tipo", "vazia"))
		# setinha de cor: gira para a anterior ou a próxima
		# (dono qualquer vaga, convidado só a própria)
		var giro := seta_cor_no_ponto(vaga, capacidade, mp)
		if giro != 0:
			var cor_atual := SALA.cor_da_vaga(net.sala_vagas, vaga)
			var cor_nova := posmod(cor_atual + giro, SALA.total_cores())
			if dono:
				_cfg_erro(g, net.host_pintar_vaga(vaga, cor_nova))
			elif tipo == "humano" and int(v.get("peer", 0)) == my_id(g):
				net.sala_pintar_minha_vaga(cor_nova)
				g.sfx.play("click")
			return
		var rodape_y := r.end.y - 56
		var bw := (r.size.x - 18) * 0.5
		if tipo == "vazia":
			if dono and Rect2(r.position.x + 6, rodape_y + 32, bw, 20).has_point(mp) and not bool(cfg.get("sem_bots", false)):
				_cfg_erro(g, net.host_bot_na_vaga(vaga))
			elif dono and Rect2(r.position.x + 12 + bw, rodape_y + 32, bw, 20).has_point(mp):
				_cfg_erro(g, net.host_mover(mover_peer if mover_peer != 0 else 1, vaga))
				mover_peer = 0
			elif not dono:
				net.sala_trocar_vaga(vaga)
			g.sfx.play("click")
			return
		if tipo == "bot" and dono:
			if Rect2(r.position.x + 6, rodape_y + 22, bw, 22).has_point(mp):
				net.host_bot_dificuldade(vaga, posmod(clampi(int(v.get("dif", 1)), 0, 2) + 1, 3))
			elif Rect2(r.position.x + 12 + bw, rodape_y + 22, bw, 22).has_point(mp):
				net.host_tirar_bot(vaga)
			g.sfx.play("click")
			return
		if tipo == "humano" and dono:
			var peer := int(v.get("peer", 0))
			if peer != 1 and Rect2(r.position.x + 6, rodape_y + 34, bw, 20).has_point(mp):
				mover_peer = 0 if mover_peer == peer else peer
				if mover_peer != 0:
					net.say_status("Clique numa vaga livre para mover %s." % str(net.players[peer].get("n", "")))
			elif peer != 1 and Rect2(r.position.x + 12 + bw, rodape_y + 34, bw, 20).has_point(mp):
				net.host_expulsar(peer)
			g.sfx.play("click")
			return
	if ready_btn().has_point(mp):
		var me := my_id(g)
		net.sala_pronto(not bool(net.players.get(me, {}).get("pronto", false)))
		g.sfx.play("lockin")
		return
	if dono and start_btn().has_point(mp):
		var err: String = net.start()
		if err != "":
			net.say_status(err)
		return
	if leave_btn().has_point(mp):
		net.leave()
		mover_peer = 0
		net.say_status("Você saiu da sala.")
		g.sfx.play("click")


static func _cfg_erro(g, err: String) -> void:
	if err != "":
		g.net.say_status(err)
	g.sfx.play("click")


static func key(g, code: int) -> bool:
	if g.chat_open:
		if code == KEY_ESCAPE:
			g.close_chat()
		return true
	for k in ["lan_nome", "lan_senha_criar", "lan_ip", "lan_senha_entrar", "lan_chat"]:
		if g.city.has(k) and is_instance_valid(g.city[k]) and g.city[k].has_focus():
			if code == KEY_ESCAPE:
				g.city[k].release_focus()
			return true
	if code == KEY_ESCAPE:
		close(g)
		return true
	if code in [KEY_ENTER, KEY_KP_ENTER]:
		# este Enter só abre o chat: se chegasse ao campo, enviaria vazio e fecharia a digitação
		g.get_viewport().set_input_as_handled()
		if g.net.role != "" and not g.net.players.is_empty():
			le(g, "lan_chat").grab_focus()
		return true
	return true
