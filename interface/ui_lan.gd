extends RefCounted
# PAINEL "JOGAR EM REDE" (aba JOGAR -> CONTRA JOGADORES -> HOSPEDAR / ENTRAR). Regras da rede em net.gd.

const UI := preload("res://interface/ui.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const DIM := Color(0.66, 0.64, 0.7)
const TEAM_COL := [Color(0.45, 0.7, 1.0), Color(1.0, 0.45, 0.4)]
const P := Rect2(130, 74, 700, 500)


static func open(g, host_now: bool) -> void:
	g.lan_open = true
	if host_now and g.net.role == "":
		var err: String = g.net.host()
		if err != "":
			g.net.say_status(err)
	g.sfx.play("click")


static func close(g) -> void:
	g.lan_open = false
	for k in ["lan_ip", "lan_chat"]:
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
	if k == "lan_ip":
		e.max_length = 64
		e.placeholder_text = "IP do anfitrião (ex.: 25.10.20.30)"
		e.position = Vector2(P.position.x + 372.0, P.position.y + 132.0)
		e.size = Vector2(300, 32)
		e.text = str(g.settings.get("lan_ip", ""))
		e.text_submitted.connect(func(_t): do_join(g))
	else:
		e.max_length = 80
		e.placeholder_text = "Conversar na sala... (ENTER envia)"
		e.position = Vector2(P.position.x + 18.0, P.end.y - 46.0)
		e.size = Vector2(430, 30)
		e.text_submitted.connect(func(t):
			g.net.send_chat(t)
			e.text = "")
	g.ui_layer.add_child(e)
	g.city[k] = e
	return e


# chamado a cada quadro pelo main: mostra as caixas de texto certas
static func sync_inputs(g) -> void:
	var show: bool = g.state == "hub" and g.lan_open and not g.pause_open
	var connected: bool = g.net.role != "" and not g.net.players.is_empty()
	if g.city.has("lan_ip") or (show and not connected):
		le(g, "lan_ip").visible = show and g.net.role == ""
	if g.city.has("lan_chat") or (show and connected):
		le(g, "lan_chat").visible = show and connected


static func do_join(g) -> void:
	var ip := le(g, "lan_ip").text.strip_edges()
	var err: String = g.net.join(ip)
	if err != "":
		g.net.say_status(err)
	else:
		g.settings["lan_ip"] = ip
		le(g, "lan_ip").release_focus()
	g.sfx.play("click")


# ---------------------------------------------------------------- retângulos
static func close_rect() -> Rect2:
	return Rect2(P.end.x - 34.0, P.position.y + 8.0, 26.0, 26.0)


static func host_btn() -> Rect2:
	return Rect2(P.position.x + 40.0, P.position.y + 176.0, 260.0, 40.0)


static func join_btn() -> Rect2:
	return Rect2(P.position.x + 372.0, P.position.y + 176.0, 300.0, 40.0)


static func mode_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 470.0 + i * 74.0, P.position.y + 66.0, 68.0, 24.0)


static func row_rect(team: int, i: int) -> Rect2:
	return Rect2(P.position.x + 18.0 + team * 336.0, P.position.y + 128.0 + i * 52.0, 328.0, 48.0)


static func arrow_rect(r: Rect2, d: int) -> Rect2:
	return Rect2(r.end.x - (58.0 if d < 0 else 30.0), r.position.y + 12.0, 24.0, 24.0)


static func swap_rect(r: Rect2) -> Rect2:
	return Rect2(r.end.x - 120.0, r.position.y + 12.0, 56.0, 24.0)


static func start_btn() -> Rect2:
	return Rect2(P.end.x - 232.0, P.end.y - 92.0, 214.0, 40.0)


static func leave_btn() -> Rect2:
	return Rect2(P.end.x - 232.0, P.end.y - 46.0, 214.0, 30.0)


static func team_rows(g, team: int) -> Array:
	return g.net.order.filter(func(id): return g.net.players.has(id) and int(g.net.players[id]["team"]) == team)


static func my_id(g) -> int:
	return g.multiplayer.get_unique_id() if g.net.role != "" else 0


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
	UI.text_serif(g, "JOGAR EM REDE", Vector2(P.position.x, P.position.y + 36.0), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
	UI.text(g, "Mesma rede (LAN) ou pela internet com Hamachi, Radmin VPN ou ZeroTier", Vector2(P.position.x, P.position.y + 58.0), 12, DIM, HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
	UI.section(g, "HOSPEDAR", Vector2(P.position.x + 40.0, P.position.y + 104.0), 15)
	g.draw_multiline_string(ThemeDB.fallback_font, Vector2(P.position.x + 40.0, P.position.y + 126.0), UI.IDIOMA.t("Você abre a sala, escolhe o modo (1x1 ou 3x3) e os amigos entram pelo seu IP."), HORIZONTAL_ALIGNMENT_LEFT, 270.0, 12, 3, Color(0.85, 0.82, 0.78))
	g.UIH.big_button(g, host_btn(), "CRIAR SALA", mp, true, 16)
	UI.section(g, "ENTRAR", Vector2(P.position.x + 372.0, P.position.y + 104.0), 15)
	g.UIH.big_button(g, join_btn(), "ENTRAR NA SALA" if g.net.role == "" else "CONECTANDO...", mp, g.net.role == "", 16)
	g.draw_line(Vector2(P.position.x + 336.0, P.position.y + 96.0), Vector2(P.position.x + 336.0, P.position.y + 226.0), Color(0.4, 0.34, 0.26), 1.0)
	# guia
	var y := P.position.y + 262.0
	UI.section(g, "JOGAR PELA INTERNET (HAMACHI / RADMIN VPN)", Vector2(P.position.x + 40.0, y), 13, 400.0)
	var steps := [
		"1. Todos instalam o mesmo programa (Hamachi ou Radmin VPN, grátis) e entram na mesma rede dele.",
		"2. Quem hospeda clica em CRIAR SALA e passa o IP que aparece: 25.x.x.x no Hamachi, 26.x.x.x no Radmin.",
		"3. Os outros digitam esse IP aqui e clicam em ENTRAR NA SALA.",
		"4. Se não conectar: no PC de quem hospeda, deixe o Windows liberar o jogo no firewall (redes privadas),",
		"    ou libere a porta UDP 7777. Na mesma casa (mesmo Wi-Fi) basta o IP de rede local (192.168...).",
		"Todos precisam da mesma versão do jogo. Vagas vazias no 3x3 viram bots."]
	for i in range(steps.size()):
		UI.text(g, steps[i], Vector2(P.position.x + 48.0, y + 26.0 + i * 22.0), 12, Color(0.88, 0.86, 0.82) if i < 5 else DIM)


static func draw_room(g, mp: Vector2) -> void:
	var net = g.net
	var host_name: String = str(net.players.get(1, {}).get("n", "?"))
	UI.text_serif(g, "SALA DE " + host_name.to_upper(), Vector2(P.position.x + 20.0, P.position.y + 34.0), 20, GOLD)
	if net.role == "host":
		var ips: Array = net.my_ips()
		var s := "Seu IP para os amigos: " + ("  ·  ".join(ips.map(func(a): return "%s (%s)" % [a[0], a[1]])) if not ips.is_empty() else "nenhum IP encontrado")
		UI.text(g, s, Vector2(P.position.x + 20.0, P.position.y + 56.0), 12, Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_LEFT, P.size.x - 60.0, true)
		UI.text(g, "porta UDP %d" % net.PORT, Vector2(P.position.x + 20.0, P.position.y + 74.0), 10, DIM)
	else:
		UI.text(g, "Conectado em %s. Quem começa a partida é o anfitrião." % net.last_ip, Vector2(P.position.x + 20.0, P.position.y + 56.0), 12, DIM)
	UI.text(g, "MODO", Vector2(P.position.x + 426.0, P.position.y + 83.0), 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for i in range(2):
		var mname: String = ["1x1", "3x3"][i]
		g.UIH.pill(g, mode_rect(i), mname, net.lobby_mode == mname, mp if net.role == "host" else Vector2(-99, -99), 12)
	var me := my_id(g)
	for team in range(2):
		var x := P.position.x + 18.0 + team * 336.0
		UI.text(g, ["TIME AZUL", "TIME VERMELHO"][team], Vector2(x, P.position.y + 118.0), 12, TEAM_COL[team], HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var ids := team_rows(g, team)
		var max_rows := 3 if net.lobby_mode == "3x3" else 1
		for i in range(maxi(max_rows, ids.size())):
			var r := row_rect(team, i)
			if i >= ids.size():
				g.draw_rect(r, Color(0.05, 0.05, 0.07, 0.6))
				g.draw_rect(r, Color(0.25, 0.23, 0.22), false, 1.0)
				UI.text(g, "vaga livre" + ("  ·  bot entra" if net.lobby_mode == "3x3" else ""), Vector2(r.position.x, r.get_center().y + 4.0), 11, DIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
				continue
			var id: int = ids[i]
			var p: Dictionary = net.players[id]
			var mine := id == me
			g.draw_rect(r, Color(0.1, 0.09, 0.12, 0.95) if not r.has_point(mp) else Color(0.14, 0.12, 0.16, 0.95))
			g.draw_rect(r, TEAM_COL[team] if mine else Color(0.32, 0.28, 0.26), false, 1.5)
			UI.portrait(g, p["cls"], Rect2(r.position.x + 4.0, r.position.y + 4.0, 40.0, 40.0))
			UI.text(g, str(p["n"]) + ("  (você)" if mine else "") + ("  ★" if id == 1 else ""), Vector2(r.position.x + 52.0, r.position.y + 20.0), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 170.0, true)
			UI.text(g, "%s  ·  nv %d" % [str(g.BAL.get(p["cls"], {}).get("heroi", p["cls"])), int(p.get("lv", 1))], Vector2(r.position.x + 52.0, r.position.y + 38.0), 11, DIM)
			if mine:
				g.UIH.UICITY.button(g, arrow_rect(r, -1), "<", mp)
				g.UIH.UICITY.button(g, arrow_rect(r, 1), ">", mp)
			if mine or net.role == "host":
				g.UIH.UICITY.button(g, swap_rect(r), "TIME", mp, TEAM_COL[1 - team])
	# conversa
	var cr := Rect2(P.position.x + 18.0, P.end.y - 172.0, 430.0, 122.0)
	g.draw_rect(cr, Color(0.02, 0.02, 0.03, 0.85))
	g.draw_rect(cr, Color(0.3, 0.26, 0.22), false, 1.0)
	var lines: Array = net.chat_log.slice(-7)
	for i in range(lines.size()):
		var who: String = lines[i][0]
		UI.text(g, (who + ": " if who != "" else "· ") + str(lines[i][1]), Vector2(cr.position.x + 8.0, cr.position.y + 18.0 + i * 16.0), 11, Color(0.95, 0.92, 0.85) if who != "" else Color(0.65, 0.85, 1.0), HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 16.0)
	if net.role == "host":
		var why: String = net.can_start()
		g.UIH.big_button(g, start_btn(), "COMEÇAR", mp, why == "", 18)
		if why != "":
			UI.text(g, why, Vector2(start_btn().position.x - 10.0, start_btn().position.y - 8.0), 10, Color(1, 0.7, 0.55), HORIZONTAL_ALIGNMENT_CENTER, start_btn().size.x + 20.0)
	else:
		UI.text(g, "Esperando o anfitrião começar...", Vector2(start_btn().position.x, start_btn().get_center().y + 5.0), 13, DIM, HORIZONTAL_ALIGNMENT_CENTER, start_btn().size.x)
	g.UIH.UICITY.button(g, leave_btn(), "FECHAR A SALA" if net.role == "host" else "SAIR DA SALA", mp, Color(0.9, 0.45, 0.4))


# ---------------------------------------------------------------- cliques
static func click(g, mp: Vector2) -> void:
	var net = g.net
	if close_rect().has_point(mp) or not P.has_point(mp):
		close(g)
		return
	if net.role == "" or net.players.is_empty():
		if host_btn().has_point(mp):
			var err: String = net.host()
			if err != "":
				net.say_status(err)
			g.sfx.play("lockin")
		elif join_btn().has_point(mp) and net.role == "":
			do_join(g)
		return
	if net.role == "host":
		for i in range(2):
			if mode_rect(i).has_point(mp):
				net.host_set_mode(["1x1", "3x3"][i])
				g.sfx.play("click")
				return
	var me := my_id(g)
	for team in range(2):
		var ids := team_rows(g, team)
		for i in range(ids.size()):
			var r := row_rect(team, i)
			var id: int = ids[i]
			if id == me and (arrow_rect(r, -1).has_point(mp) or arrow_rect(r, 1).has_point(mp)):
				var d := -1 if arrow_rect(r, -1).has_point(mp) else 1
				var cur: String = net.players[id]["cls"]
				var nc: String = g.ORDER[posmod(g.ORDER.find(cur) + d, g.ORDER.size())]
				g.my_cls = nc
				net.players[id]["cls"] = nc
				net.set_me("cls", nc)
				g.sfx.play("click")
				return
			if swap_rect(r).has_point(mp) and (id == me or net.role == "host"):
				if net.role == "host":
					net.host_set_team(id, 1 - team)
				else:
					net.set_me("team", 1 - team)
				g.sfx.play("click")
				return
	if net.role == "host" and start_btn().has_point(mp):
		var err: String = net.start()
		if err != "":
			net.say_status(err)
		return
	if leave_btn().has_point(mp):
		net.leave()
		net.say_status("Você saiu da sala.")
		g.sfx.play("click")


static func key(g, code: int) -> bool:
	for k in ["lan_ip", "lan_chat"]:
		if g.city.has(k) and is_instance_valid(g.city[k]) and g.city[k].has_focus():
			if code == KEY_ESCAPE:
				g.city[k].release_focus()
			return true
	if code == KEY_ESCAPE:
		close(g)
		return true
	if code in [KEY_ENTER, KEY_KP_ENTER] and g.net.role != "":
		le(g, "lan_chat").grab_focus()
		return true
	return true
