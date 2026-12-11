extends RefCounted
# Menu do ESC dentro da partida: continuar, configurações, voltar ao lobby e sair do jogo.
# O jogo fica parado enquanto o menu está aberto. As configurações ficam salvas neste PC (accounts.cfg, seção meta).

const UI := preload("res://interface/ui.gd")
const UIT := preload("res://interface/ui_teclas.gd")   # página "teclas e controle"
const CTRL := preload("res://nucleo/controles.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.05, 0.06, 0.1, 0.96)
const LINE := Color(0.42, 0.34, 0.25)
const PANEL := Rect2(300, 70, 360, 466)

const DEFAULTS := {"volume": 0.8, "musica": 0.6, "tela_cheia": false, "numeros_dano": true, "tremor": 1.0, "mostrar_fps": false, "compartilhar": true, "som_hover": true}


# ---------------------------------------------------------------- configurações
static func load_settings(g) -> void:
	var s: Dictionary = DEFAULTS.duplicate()
	if g.accounts != null:
		var saved = g.accounts.cf.get_value("meta", "config", {})
		if typeof(saved) == TYPE_DICTIONARY:
			s.merge(saved, true)
	# idioma: na primeira vez segue o idioma do Windows (português ou inglês)
	if not s.has("idioma"):
		s["idioma"] = "pt" if g.headless or OS.get_locale_language() == "pt" else "en"
	g.settings = s
	CTRL.aplicar(s)   # teclas e controle escolhidos (nucleo/controles.gd)
	apply(g)


static func save_settings(g) -> void:
	if g.accounts == null or g.headless:
		return
	g.accounts.cf.set_value("meta", "config", g.settings)
	g.accounts.cf.save(g.ACC.FILE)


static func apply(g) -> void:
	UI.IDIOMA.definir(str(g.settings.get("idioma", "pt")))   # interface/idioma.gd
	var v: float = clampf(float(g.settings.get("volume", 0.8)), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(0, v <= 0.001)
	if not g.headless:
		var fs: bool = g.settings.get("tela_cheia", false)
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (not fs and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)


# ---------------------------------------------------------------- abrir / fechar
static func open(g) -> void:
	g.pause_open = true
	g.pause_page = "main"
	if g.P.size() > 0:
		g.P[0].aim = ""
	g.sfx.play("click")


static func close(g) -> void:
	g.pause_open = false
	save_settings(g)


static func back(g) -> void:
	if g.pause_page == "teclas":
		g.pause_page = "config"
	elif g.pause_page == "main" or g.state in ["hub", "login"]:
		close(g)
	else:
		g.pause_page = "main"
	g.sfx.play("click", -6.0)


# ---------------------------------------------------------------- botões
static func buttons(g) -> Array:
	var out: Array = []
	var x := PANEL.position.x + 40
	var w := PANEL.size.x - 80
	var y := PANEL.position.y + 80
	match g.pause_page:
		"main":
			var leave := "VOLTAR AO EDITOR" if g.test_map != "" else "VOLTAR AO LOBBY"
			for b in [["resume", "CONTINUAR"], ["config", "CONFIGURAÇÕES"], ["leave", leave], ["quit", "SAIR DO JOGO"]]:
				out.append([Rect2(x, y, w, 44), b[0], b[1]])
				y += 56
		"config":
			out.append([Rect2(x + 150, y, 28, 26), "vol-", "-"])
			out.append([Rect2(x + 252, y, 28, 26), "vol+", "+"])
			y += 31
			out.append([Rect2(x + 150, y, 28, 26), "mus-", "-"])
			out.append([Rect2(x + 252, y, 28, 26), "mus+", "+"])
			y += 31
			out.append([Rect2(x + 150, y, 130, 26), "som_hover", ""])
			y += 31
			out.append([Rect2(x + 150, y, 130, 26), "tela_cheia", ""])
			y += 31
			out.append([Rect2(x + 150, y, 130, 26), "numeros_dano", ""])
			y += 31
			out.append([Rect2(x + 150, y, 130, 26), "tremor", ""])
			y += 31
			out.append([Rect2(x + 150, y, 130, 26), "zoom", ""])
			y += 31
			out.append([Rect2(x + 150, y, 130, 26), "mostrar_fps", ""])
			y += 31
			out.append([Rect2(x + 150, y, 130, 26), "compartilhar", ""])
			y += 31
			out.append([Rect2(x + 150, y, 130, 26), "teclas", "ALTERAR"])
			out.append([Rect2(x, PANEL.end.y - 56, w, 38), "back", "VOLTAR"])
		"confirm_leave", "confirm_quit":
			out.append([Rect2(x, y + 110, w * 0.5 - 6, 42), "yes", "SIM, SAIR"])
			out.append([Rect2(x + w * 0.5 + 6, y + 110, w * 0.5 - 6, 42), "back", "CANCELAR"])
	return out


static func click(g, mp: Vector2) -> void:
	if g.pause_page == "teclas":
		UIT.click(g, mp)
		return
	for b in buttons(g):
		if b[0].has_point(mp):
			press(g, b[1])
			return


static func press(g, id: String) -> void:
	g.sfx.play("click", -4.0)
	match id:
		"resume":
			close(g)
		"config":
			g.pause_page = "config"
		"teclas":
			g.pause_page = "teclas"
		"leave":
			# sala de treino e teste do editor saem direto; partida de verdade pergunta (conta como derrota)
			if g.mode == "treino":
				close(g)
				g.leave_match()
			else:
				g.pause_page = "confirm_leave"
		"quit":
			g.pause_page = "confirm_quit"
		"yes":
			if g.pause_page == "confirm_quit":
				save_settings(g)
				if g.mode != "treino" and g.state == "play":
					g.finish_match(false, true)
				g.get_tree().quit()
			else:
				close(g)
				g.leave_match()
		"back":
			if g.state in ["hub", "login"]:
				close(g)
			else:
				g.pause_page = "main"
		"vol-", "vol+":
			var v: float = g.settings.get("volume", 0.8)
			g.settings["volume"] = clampf(snappedf(v + (0.1 if id == "vol+" else -0.1), 0.1), 0.0, 1.0)
			apply(g)
		"mus-", "mus+":
			var mv: float = g.settings.get("musica", 0.6)
			g.settings["musica"] = clampf(snappedf(mv + (0.1 if id == "mus+" else -0.1), 0.1), 0.0, 1.0)
		"tela_cheia", "numeros_dano", "mostrar_fps":
			g.settings[id] = not g.settings.get(id, false)
			apply(g)
		"som_hover":
			g.settings[id] = not g.settings.get(id, true)
			save_settings(g)
		"compartilhar":
			g.settings[id] = not g.settings.get(id, true)
			g.TEL.set_enabled(g, g.settings[id])
			save_settings(g)
		"tremor":
			var t: float = g.settings.get("tremor", 1.0)
			g.settings["tremor"] = 0.5 if t >= 1.0 else (0.0 if t >= 0.5 else 1.0)
		"zoom":
			var steps := [0.6, 0.7, 0.8, 0.9, 1.0, 1.15, 1.3]
			var i := 0
			for k in range(steps.size()):
				if g.view_zoom_target >= steps[k] - 0.01:
					i = k
			g.view_zoom_target = clampf(steps[(i + 1) % steps.size()], g.ZOOM_MIN, g.ZOOM_MAX)
			g.save_zoom()


static func key(g, code: int) -> void:
	if g.pause_page == "teclas":
		UIT.key(g, code)
		return
	match code:
		KEY_ESCAPE:
			back(g)
		KEY_ENTER, KEY_KP_ENTER:
			if g.pause_page == "main":
				close(g)


# ---------------------------------------------------------------- desenho
static func draw(g) -> void:
	g.draw_set_transform_matrix(g.transform.affine_inverse())
	if g.pause_page == "teclas":
		UIT.draw(g)
		return
	var mp: Vector2 = g.get_global_mouse_position()
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.01, 0.01, 0.04, 0.62))
	UI.panel_bg(g, PANEL)
	UI.deco_frame(g, PANEL)
	var top := Vector2(PANEL.get_center().x, PANEL.position.y)
	UI.gem(g, top, 8.0, GOLD)
	UI.gem(g, top, 4.0, Color(0.8, 0.15, 0.1))
	var title: String = {"main": "PAUSA", "config": "CONFIGURAÇÕES", "confirm_leave": "VOLTAR AO LOBBY?", "confirm_quit": "SAIR DO JOGO?"}.get(g.pause_page, "")
	UI.text(g, title, Vector2(PANEL.position.x, PANEL.position.y + 46), 26, GOLD, HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, true)
	var x := PANEL.position.x + 40
	if g.pause_page == "main":
		var sub: String = {"1x1": "1 x 1", "3x3": "3 x 3", "ffa": "Todos contra todos", "treino": "Sala de treino"}.get(g.mode, g.mode)
		UI.text(g, sub + "  ·  o jogo está parado", Vector2(PANEL.position.x, PANEL.position.y + 66), 11, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x)
	elif g.pause_page == "config":
		var y := PANEL.position.y + 80
		var rows := [["Volume geral", "volume"], ["Música", "musica"], ["Som ao passar o mouse", ""], ["Tela cheia", ""], ["Números de dano", ""],
			["Tremor da tela", ""], ["Zoom da câmera", ""], ["Mostrar FPS", ""], ["Enviar desempenho", ""], ["Teclas e controle", ""]]
		for r in rows:
			UI.text(g, r[0], Vector2(x, y + 18), 13, Color.WHITE)
			if r[1] != "":
				var val := float(g.settings.get(r[1], 0.8 if r[1] == "volume" else 0.6))
				UI.text(g, "%d%%" % int(round(val * 100.0)), Vector2(x + 180, y + 18), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 70.0, true)
				g.draw_rect(Rect2(x + 182, y + 22, 66, 3), Color(0, 0, 0, 0.6))
				g.draw_rect(Rect2(x + 182, y + 22, 66 * val, 3), GOLD)
			y += 31
		UI.text(g, "Rodinha do mouse também muda o zoom na partida", Vector2(PANEL.position.x, PANEL.end.y - 68), 9, Color(0.65, 0.68, 0.8), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x)
	else:
		var msg := "A partida conta como derrota (abandono)." if g.pause_page == "confirm_leave" else "Se estiver numa partida, ela conta como derrota."
		if g.pause_page == "confirm_quit" and g.mode == "treino":
			msg = "O jogo vai fechar."
		g.draw_multiline_string(ThemeDB.fallback_font, Vector2(x, PANEL.position.y + 120), UI.IDIOMA.t(msg), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x - 80, 14, -1, Color(0.9, 0.9, 0.95))
	for b in buttons(g):
		var r: Rect2 = b[0]
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		var label: String = b[2]
		var on := false
		match b[1]:
			"tela_cheia", "numeros_dano", "mostrar_fps":
				on = g.settings.get(b[1], false)
				label = "LIGADO" if on else "DESLIGADO"
			"compartilhar", "som_hover":
				on = g.settings.get(b[1], true)
				label = "LIGADO" if on else "DESLIGADO"
			"tremor":
				var t: float = g.settings.get("tremor", 1.0)
				label = "NORMAL" if t >= 1.0 else ("FRACO" if t >= 0.5 else "DESLIGADO")
				on = t > 0.0
			"zoom":
				label = "%.2fx" % g.view_zoom_target
				on = true
		var main_btn: bool = b[1] in ["resume", "yes"]
		var fs := 15 if r.size.y >= 38 else 11
		if r.size.y >= 30:
			UI.ornate_button(g, r, label, fs, hov, true, main_btn)
		else:
			# botões pequenos das configurações: mesmo estilo, sem enfeites nas pontas
			g.draw_rect(r, Color(0.36, 0.2, 0.06, 0.9) if on else Color(0.07, 0.05, 0.05, 0.85))
			g.draw_rect(r, Color(1.0, 0.86, 0.5) if hov else (GOLD if on else LINE), false, 1.0)
			UI.text_serif(g, label, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + fs * 0.36), fs, Color(1.0, 0.95, 0.82), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 1)
	if g.pause_page == "main":
		UI.text(g, "ESC continua", Vector2(PANEL.position.x, PANEL.end.y - 12), 9, Color(0.6, 0.62, 0.75), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x)
