extends RefCounted
# SALA PERSONALIZADA (aba JOGAR -> CONTRA JOGADORES): criar com nome e senha, entrar pela
# lista, código ou IP, dois times com vagas, bots por vaga, pronto de todos e chat.
# Regra e rede em rede/net.gd + rede/sala_personalizada.gd. Herói só se escolhe depois
# que o dono inicia (seleção), nunca dentro da sala.

const UI := preload("res://interface/ui.gd")
const SALA := preload("res://rede/sala_personalizada.gd")
const PONTOS := preload("res://nucleo/pontos_partida.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const DIM := Color(0.66, 0.64, 0.7)
const TEAM_COL := [Color(0.45, 0.7, 1.0), Color(1.0, 0.45, 0.4)]
const VERDE := Color(0.4, 0.9, 0.5)
const P := Rect2(36, 34, 888, 532)
const SALAS_MAX := 4
static var mover_peer := 0   # dono clicou MOVER num jogador; o próximo clique numa vaga livre move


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
		chat.position = Vector2(P.position.x + 20, P.end.y - 42)
		chat.size = Vector2(520, 30)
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


# opções da sala: modo (0 Ascensão, 1 Caos), tamanho, mapa e draft
static func mode_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 20 + i * 118, P.position.y + 78, 112, 28)


static func size_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 268 + i * 58, P.position.y + 78, 52, 28)


static func mapa_rect() -> Rect2:
	return Rect2(P.position.x + 452, P.position.y + 78, 140, 28)


static func draft_rect() -> Rect2:
	return Rect2(P.position.x + 600, P.position.y + 78, 116, 28)


# preset do Christopher: Ascensão 1v1 só com humano, sem preencher com bot
static func sem_bots_rect() -> Rect2:
	return Rect2(P.position.x + 724, P.position.y + 78, 144, 28)


# slider da meta de pontos: clicar na trilha ajusta (passo em data/pontos_partida.json)
static func meta_slider_rect() -> Rect2:
	return Rect2(P.position.x + 150, P.position.y + 116, 430, 22)


static func copiar_rect() -> Rect2:
	return Rect2(P.end.x - 148, P.position.y + 38, 120, 26)


static func slot_rect(vaga: int, tamanho: int) -> Rect2:
	var team := SALA.time_da_vaga(vaga, tamanho)
	var pos := SALA.posicao_da_vaga(vaga, tamanho)
	return Rect2(P.position.x + 20 + team * 436, P.position.y + 150 + pos * 56, 424, 50)


static func ready_btn() -> Rect2:
	return Rect2(P.position.x + 564, P.end.y - 132, 304, 40)


static func start_btn() -> Rect2:
	return Rect2(P.position.x + 564, P.end.y - 86, 304, 42)


static func leave_btn() -> Rect2:
	return Rect2(P.position.x + 564, P.end.y - 38, 304, 30)


static func my_id(g) -> int:
	return g.multiplayer.get_unique_id() if g.net.role != "" else 0


static func nome_modo(m: String) -> String:
	# modo da descoberta: ascensao ou caos1v1/caos2v2/caos3v3
	if m == "ascensao":
		return "ASCENSÃO"
	if m.begins_with("caos"):
		return "CAOS " + m.substr(4).replace("v", "v")
	return m.to_upper()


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
	UI.panel_bg(g, P)
	UI.deco_frame(g, P)
	g.UIH.UICITY.button(g, close_rect(), "X", mp, Color(0.9, 0.4, 0.35))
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
	g.UIH.big_button(g, host_btn(), "CRIAR SALA", mp, true, 17)
	g.UIH.big_button(g, join_btn(), "ENTRAR", mp, g.net.role == "", 17)
	UI.text(g, "Você escolhe modo, tamanho, mapa, bots e draft dentro da sala.", Vector2(P.position.x + 28, P.position.y + 264), 11, DIM)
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
	g.UIH.UICITY.button(g, refresh_btn(), "ATUALIZAR", mp, Color(0.55, 0.75, 0.95))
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
		UI.text(g, ("🔒 " if bool(s.get("tem_senha", false)) else "") + str(s["n"]), Vector2(r.position.x + 10, yy), 14, c, HORIZONTAL_ALIGNMENT_LEFT, 250, true)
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
	var mapa := str(cfg.get("mapa", ""))
	return "Mapa: Padrão" if mapa == "" else "Mapa: " + mapa.capitalize()


static func draw_room(g, mp: Vector2) -> void:
	var net = g.net
	var cfg: Dictionary = net.sala_cfg
	var dono: bool = net.role == "host"
	UI.text_serif(g, str(cfg.get("nome", "Sala personalizada")).to_upper(), Vector2(P.position.x + 20, P.position.y + 34), 21, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 560, true)
	var convite := "Código: %s" % str(cfg.get("codigo", ""))
	if dono:
		var ips: Array = net.my_ips()
		convite += "   ·   IP: " + (str(ips[0][0]) if not ips.is_empty() else "nenhum")
	else:
		convite += "   ·   Dono: " + str(net.players.get(1, {}).get("n", "?"))
	UI.text(g, convite, Vector2(P.position.x + 20, P.position.y + 58), 12, Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_LEFT, 640, true)
	g.UIH.UICITY.button(g, copiar_rect(), "COPIAR CONVITE", mp, Color(0.55, 0.75, 0.95))
	# opções (só o dono muda; convidado vê)
	var mp_op: Vector2 = mp if dono else Vector2(-99, -99)
	g.UIH.pill(g, mode_rect(0), "ASCENSÃO", str(cfg.get("modo", "")) == "ascensao", mp_op, 13)
	g.UIH.pill(g, mode_rect(1), "CAOS", str(cfg.get("modo", "")) == "caos", mp_op, 13)
	for i in range(3):
		g.UIH.pill(g, size_rect(i), "%dv%d" % [i + 1, i + 1], int(cfg.get("tamanho", 1)) == i + 1, mp_op, 13)
	g.UIH.pill(g, mapa_rect(), mapa_rotulo(g), false, mp_op if str(cfg.get("modo", "")) == "caos" else Vector2(-99, -99), 12)
	g.UIH.pill(g, draft_rect(), "DRAFT: " + ("LIGADO" if bool(cfg.get("draft", true)) else "DESLIGADO"), bool(cfg.get("draft", true)), mp_op, 11)
	g.UIH.pill(g, sem_bots_rect(), "1v1 SEM BOTS", bool(cfg.get("sem_bots", false)), mp_op, 12)
	# meta de pontos com slider (só o dono muda; convidado vê o valor)
	var meta_atual := int(cfg.get("meta_pontos", 1000))
	UI.text(g, "META DE PONTOS", Vector2(P.position.x + 20, P.position.y + 131), 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var sr := meta_slider_rect()
	var frac := clampf(float(meta_atual - PONTOS.valor("meta_minima", 300)) / float(maxi(1, PONTOS.valor("meta_maxima", 3000) - PONTOS.valor("meta_minima", 300))), 0.0, 1.0)
	g.draw_rect(Rect2(sr.position.x, sr.get_center().y - 3, sr.size.x, 6), Color(0.16, 0.14, 0.2))
	g.draw_rect(Rect2(sr.position.x, sr.get_center().y - 3, sr.size.x * frac, 6), GOLD)
	g.draw_circle(Vector2(sr.position.x + sr.size.x * frac, sr.get_center().y), 9.0, Color(1, 0.9, 0.6))
	g.draw_arc(Vector2(sr.position.x + sr.size.x * frac, sr.get_center().y), 9.0, 0, TAU, 24, GOLD, 2.0)
	UI.text(g, "%d pontos para vencer" % meta_atual, Vector2(sr.end.x + 14, P.position.y + 131), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 240, true)
	var tamanho := int(cfg.get("tamanho", 1))
	for team in range(2):
		var x := P.position.x + 20 + team * 436
		UI.text(g, ["TIME AZUL", "TIME VERMELHO"][team], Vector2(x, P.position.y + 136), 13, TEAM_COL[team], HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for vaga in range(net.sala_vagas.size()):
		draw_vaga(g, mp, vaga, tamanho)
	draw_chat(g)
	# pronto e iniciar
	var me := my_id(g)
	var meu_pronto: bool = bool(net.players.get(me, {}).get("pronto", false))
	g.UIH.big_button(g, ready_btn(), "PRONTO ✓" if meu_pronto else "DAR PRONTO", mp, true, 17)
	var motivo: String = net.can_start()
	if dono:
		g.UIH.big_button(g, start_btn(), "REVANCHE" if net.partidas_na_sala > 0 else "INICIAR PARTIDA", mp, motivo == "", 17)
		if motivo != "":
			UI.text(g, motivo, Vector2(start_btn().position.x - 16, ready_btn().position.y - 10), 11, Color(1, 0.7, 0.55), HORIZONTAL_ALIGNMENT_CENTER, start_btn().size.x + 32, true)
	else:
		UI.text(g, motivo if motivo != "" else "Todos prontos. Esperando o dono iniciar...", Vector2(start_btn().position.x - 16, start_btn().get_center().y + 5), 12, DIM, HORIZONTAL_ALIGNMENT_CENTER, start_btn().size.x + 32, true)
	g.UIH.UICITY.button(g, leave_btn(), "FECHAR A SALA" if dono else "SAIR DA SALA", mp, Color(0.9, 0.45, 0.4))


static func draw_vaga(g, mp: Vector2, vaga: int, tamanho: int) -> void:
	var net = g.net
	var v: Dictionary = net.sala_vagas[vaga]
	var team := SALA.time_da_vaga(vaga, tamanho)
	var r := slot_rect(vaga, tamanho)
	var dono: bool = net.role == "host"
	var me := my_id(g)
	g.draw_rect(r, Color(0.1, 0.09, 0.12, 0.95) if not r.has_point(mp) else Color(0.14, 0.12, 0.16, 0.95))
	g.draw_rect(r, TEAM_COL[team], false, 1.2)
	var tipo := str(v.get("tipo", "vazia"))
	if tipo == "vazia":
		UI.text(g, "Vaga livre", Vector2(r.position.x + 14, r.get_center().y + 5), 13, DIM)
		if dono and not bool(net.sala_cfg.get("sem_bots", false)):
			g.UIH.UICITY.button(g, Rect2(r.end.x - 196, r.position.y + 11, 88, 28), "+ BOT", mp, GOLD)
			g.UIH.UICITY.button(g, Rect2(r.end.x - 100, r.position.y + 11, 88, 28), "MOVER EU" if mover_peer == 0 else "MOVER AQUI", mp, TEAM_COL[team])
		elif SALA.vaga_do_peer(net.sala_vagas, me) != vaga:
			g.UIH.UICITY.button(g, Rect2(r.end.x - 132, r.position.y + 11, 120, 28), "MUDAR PARA CÁ", mp, TEAM_COL[team])
		return
	if tipo == "bot":
		UI.text(g, "🤖 " + str(v.get("nome_bot", "Bot")), Vector2(r.position.x + 14, r.position.y + 22), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 190, true)
		UI.text(g, "Bot · pronto", Vector2(r.position.x + 14, r.position.y + 40), 11, VERDE)
		if dono:
			var dif := clampi(int(v.get("dif", 1)), 0, 2)
			g.UIH.pill(g, Rect2(r.end.x - 196, r.position.y + 11, 116, 28), g.DIFF_NAMES[dif], dif == 2, mp, 12)
			g.UIH.UICITY.button(g, Rect2(r.end.x - 72, r.position.y + 11, 60, 28), "REMOVER", mp, Color(0.9, 0.45, 0.4))
		return
	var peer := int(v.get("peer", 0))
	var jog: Dictionary = net.players.get(peer, {})
	var foto := Rect2(r.position.x + 6, r.position.y + 6, 38, 38)
	if str(jog.get("icone", "")) != "" or str(jog.get("moldura", "")) != "":
		UI.avatar_moldura(g, str(jog.get("icone", "")), str(jog.get("cls", "")), foto, str(jog.get("moldura", "")))
	else:
		g.draw_rect(foto, Color(0.16, 0.14, 0.2))
		g.draw_rect(foto, TEAM_COL[team], false, 1.2)
		UI.text(g, str(jog.get("n", "?")).substr(0, 1).to_upper(), Vector2(foto.position.x, foto.get_center().y + 8), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, foto.size.x, true)
	var nome_x := r.position.x + 54
	if str(jog.get("adorno", "")) != "":
		UI.adorno_atras(g, str(jog["adorno"]), Rect2(r.position.x + 52, r.position.y + 2, 150, 26))
		nome_x += 44
	var rotulo := str(jog.get("n", "?")) + (" (você)" if peer == me else "") + (" ★ dono" if peer == 1 else "")
	UI.text(g, rotulo, Vector2(nome_x, r.position.y + 21), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 230, true)
	var pronto: bool = bool(jog.get("pronto", false))
	UI.text(g, ("✓ PRONTO" if pronto else "aguardando pronto") + "  ·  nv %d" % int(jog.get("lv", 1)) + (("  ·  <%s>" % str(jog["title"])) if str(jog.get("title", "")) != "" else ""),
		Vector2(r.position.x + 54, r.position.y + 40), 11, VERDE if pronto else Color(1, 0.75, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 250, true)
	if dono and peer != 1:
		g.UIH.UICITY.button(g, Rect2(r.end.x - 196, r.position.y + 11, 88, 28), "MOVER" if mover_peer != peer else "MOVER...", mp, TEAM_COL[1 - team])
		g.UIH.UICITY.button(g, Rect2(r.end.x - 100, r.position.y + 11, 88, 28), "EXPULSAR", mp, Color(0.9, 0.45, 0.4))


static func draw_chat(g) -> void:
	var r := Rect2(P.position.x + 20, P.end.y - 176, 520, 126)
	g.draw_rect(r, Color(0, 0, 0, 0.35))
	g.draw_rect(r, Color(0.4, 0.34, 0.26), false, 1.0)
	UI.text(g, "CHAT DA SALA", Vector2(r.position.x + 10, r.position.y + 18), 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var linhas: Array = g.net.chat_log.slice(-5)
	for i in range(linhas.size()):
		var quem := str(linhas[i][0])
		var txt := (quem + ": " if quem != "" else "") + str(linhas[i][1])
		UI.text(g, txt, Vector2(r.position.x + 10, r.position.y + 40 + i * 17), 11, Color(0.9, 0.88, 0.84), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, true)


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
	if copiar_rect().has_point(mp):
		var ips: Array = net.my_ips()
		var convite := "Arena of Ascendants, sala %s, código %s" % [str(cfg.get("nome", "")), str(cfg.get("codigo", ""))]
		if dono and not ips.is_empty():
			convite += ", IP " + str(ips[0][0])
		DisplayServer.clipboard_set(convite)
		net.say_status("Convite copiado. Cole para o amigo.")
		g.sfx.play("click")
		return
	if dono:
		if mode_rect(0).has_point(mp) or mode_rect(1).has_point(mp):
			_cfg_erro(g, net.host_set_cfg({"modo": "ascensao" if mode_rect(0).has_point(mp) else "caos"}))
			return
		for i in range(3):
			if size_rect(i).has_point(mp):
				_cfg_erro(g, net.host_set_cfg({"tamanho": i + 1}))
				return
		if mapa_rect().has_point(mp) and str(cfg.get("modo", "")) == "caos":
			var opcoes: Array = [""] + g.list_maps()
			var atual := opcoes.find(str(cfg.get("mapa", "")))
			_cfg_erro(g, net.host_set_cfg({"mapa": opcoes[posmod(atual + 1, opcoes.size())]}))
			return
		if draft_rect().has_point(mp):
			_cfg_erro(g, net.host_set_cfg({"draft": not bool(cfg.get("draft", true))}))
			return
		if meta_slider_rect().grow(6).has_point(mp):
			var sr := meta_slider_rect()
			var frac := clampf((mp.x - sr.position.x) / sr.size.x, 0.0, 1.0)
			_cfg_erro(g, net.host_set_cfg({"meta_pontos": PONTOS.meta_limpa(PONTOS.valor("meta_minima", 300) + frac * float(PONTOS.valor("meta_maxima", 3000) - PONTOS.valor("meta_minima", 300)))}))
			return
		if sem_bots_rect().has_point(mp):
			if bool(cfg.get("sem_bots", false)):
				_cfg_erro(g, net.host_set_cfg({"sem_bots": false}))
			else:
				_cfg_erro(g, net.host_set_cfg({"modo": "ascensao", "tamanho": 1, "sem_bots": true}))
			return
	var tamanho := int(cfg.get("tamanho", 1))
	for vaga in range(net.sala_vagas.size()):
		var r := slot_rect(vaga, tamanho)
		if not r.has_point(mp):
			continue
		var v: Dictionary = net.sala_vagas[vaga]
		var tipo := str(v.get("tipo", "vazia"))
		if tipo == "vazia":
			if dono and Rect2(r.end.x - 196, r.position.y + 11, 88, 28).has_point(mp):
				_cfg_erro(g, net.host_bot_na_vaga(vaga))
			elif dono and Rect2(r.end.x - 100, r.position.y + 11, 88, 28).has_point(mp):
				_cfg_erro(g, net.host_mover(mover_peer if mover_peer != 0 else 1, vaga))
				mover_peer = 0
			elif not dono:
				net.sala_trocar_vaga(vaga)
			g.sfx.play("click")
			return
		if tipo == "bot" and dono:
			if Rect2(r.end.x - 196, r.position.y + 11, 116, 28).has_point(mp):
				net.host_bot_dificuldade(vaga, posmod(clampi(int(v.get("dif", 1)), 0, 2) + 1, 3))
			elif Rect2(r.end.x - 72, r.position.y + 11, 60, 28).has_point(mp):
				net.host_tirar_bot(vaga)
			g.sfx.play("click")
			return
		if tipo == "humano" and dono:
			var peer := int(v.get("peer", 0))
			if peer != 1 and Rect2(r.end.x - 196, r.position.y + 11, 88, 28).has_point(mp):
				mover_peer = 0 if mover_peer == peer else peer
				if mover_peer != 0:
					net.say_status("Clique numa vaga livre para mover %s." % str(net.players[peer].get("n", "")))
			elif peer != 1 and Rect2(r.end.x - 100, r.position.y + 11, 88, 28).has_point(mp):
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
	if code in [KEY_ENTER, KEY_KP_ENTER] and g.net.role != "" and not g.net.players.is_empty():
		le(g, "lan_chat").grab_focus()
		return true
	return true
