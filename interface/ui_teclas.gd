extends RefCounted
# TELA "TECLAS E CONTROLE" (Configurações > Teclas e controle)
# Clique na tecla ou no botão do controle de uma ação e aperte o novo. ESC cancela.
# Se a tecla nova já era de outra ação, as duas trocam. "PADRÃO" volta tudo para o começo.
# Tudo fica salvo nas configurações deste PC (ui_pause.gd -> accounts.cfg).
# As ações e os padrões ficam em nucleo/controles.gd (ACOES).

const UI := preload("res://interface/ui.gd")
const C := preload("res://interface/hub/componentes.gd")   # mesmas peças das abas do hub
const CTRL := preload("res://nucleo/controles.gd")
const SCROLL_CIMA := preload("res://assets/interface/binds/bind_scroll_cima.svg")
const SCROLL_BAIXO := preload("res://assets/interface/binds/bind_scroll_baixo.svg")
const GOLD := Color(0.94, 0.7, 0.29)
const LINE := Color(0.42, 0.34, 0.25)
const PANEL := Rect2(170, 9, 620, 582)
const LINHA := 22.0
const TOPO := 97.0                        # y da primeira ação
const COL_TEC := Rect2(420, 0, 160, 20)   # x e largura da coluna Teclado
const COL_PAD := Rect2(600, 0, 160, 20)   # x e largura da coluna Controle

static var espera := ""       # ação esperando a tecla nova ("" = nenhuma)
static var coluna := ""       # "teclas" ou "controle"
static var aviso := ""
static var aviso_t := 0


static func capturando() -> bool:
	return espera != ""


static func celula(i: int, col: String) -> Rect2:
	var c := COL_TEC if col == "teclas" else COL_PAD
	return Rect2(c.position.x, TOPO + i * LINHA, c.size.x, c.size.y)


static func botoes() -> Array:
	var y := PANEL.end.y - 47.0
	return [[Rect2(PANEL.position.x + 40, y, 250, 36), "padrao", "PADRÃO"], [Rect2(PANEL.end.x - 290, y, 250, 36), "voltar", "VOLTAR"]]


static func click(g, mp: Vector2) -> void:
	for b in botoes():
		if b[0].has_point(mp):
			g.sfx.play("click", -4.0)
			if b[1] == "padrao":
				CTRL.restaurar(g.settings)
				g.UIPA.save_settings(g)
				avisar("Teclas e controle voltaram ao padrão")
			else:
				g.UIPA.sair_das_teclas(g)
			return
	for i in range(CTRL.ACOES.size()):
		for col in ["teclas", "controle"]:
			if celula(i, col).has_point(mp):
				espera = CTRL.ACOES[i][0]
				coluna = col
				aviso = ""
				g.sfx.play("click", -4.0)
				return


static func key(g, code: int) -> void:
	if code == KEY_ESCAPE:
		g.UIPA.sair_das_teclas(g)
		g.sfx.play("click", -6.0)


# esperando a tecla: devolve true se usou o evento
static func capturar(g, ev: InputEvent) -> bool:
	if ev is InputEventMouseMotion:
		return false
	var k := ev as InputEventKey
	if k != null and k.pressed and k.keycode == KEY_ESCAPE:
		espera = ""
		g.sfx.play("click", -8.0, 0.8)
		return true
	var b := CTRL.de_evento(ev, coluna)
	if b.is_empty():
		# START do controle também cancela
		var jb := ev as InputEventJoypadButton
		if jb != null and jb.pressed and jb.button_index == JOY_BUTTON_START:
			espera = ""
		return true
	if CTRL.reservada(b):
		avisar("%s é fixa do jogo (pausa, chat, ADM, filtro...)" % CTRL.nome(b))
		g.sfx.play("click", -8.0, 0.6)
		return true
	var troca := CTRL.trocar(g.settings, espera, coluna, b)
	espera = ""
	g.UIPA.save_settings(g)
	g.sfx.play("select", -6.0)
	avisar(troca)
	return true


static func avisar(s: String) -> void:
	aviso = s
	aviso_t = Time.get_ticks_msec()


static func draw(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.01, 0.01, 0.04, 0.62))
	C.painel(g, PANEL, true)
	UI.text(g, "TECLAS E CONTROLE", Vector2(PANEL.position.x, PANEL.position.y + 36), 24, GOLD, HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, true)
	var pads := CTRL.controles()
	var sub := "Controle conectado: " + Input.get_joy_name(pads[0]) if not pads.is_empty() else "Nenhum controle conectado (Xbox, PlayStation e genéricos funcionam)"
	UI.text(g, sub, Vector2(PANEL.position.x, PANEL.position.y + 56), 10, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x)
	var hy := TOPO - 10.0
	UI.text(g, "AÇÃO", Vector2(PANEL.position.x + 40, hy), 11, GOLD)
	UI.text(g, "TECLADO / MOUSE", Vector2(COL_TEC.position.x, hy), 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER, COL_TEC.size.x)
	UI.text(g, "CONTROLE", Vector2(COL_PAD.position.x, hy), 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER, COL_PAD.size.x)
	var pisca: bool = int(Time.get_ticks_msec() / 350) % 2 == 0
	for i in range(CTRL.ACOES.size()):
		var a: Array = CTRL.ACOES[i]
		var y := TOPO + i * LINHA
		if i % 2 == 0:
			g.draw_rect(Rect2(PANEL.position.x + 30, y - 2, PANEL.size.x - 60, LINHA), Color(1, 1, 1, 0.03))
		UI.text(g, a[1], Vector2(PANEL.position.x + 40, y + 14), 12, Color.WHITE)
		for col in ["teclas", "controle"]:
			var r := celula(i, col)
			var esperando: bool = espera == a[0] and coluna == col
			var hov := r.has_point(mp) and not capturando()
			UI.hov(g, r, hov)   # som de hover
			var label := CTRL.nome(CTRL.atual(g.settings, a[0], col))
			if esperando:
				label = "aperte..." if pisca else ""
			g.draw_rect(r, Color(0.36, 0.2, 0.06, 0.9) if esperando else Color(0.07, 0.05, 0.05, 0.85))
			g.draw_rect(r, Color(1.0, 0.86, 0.5) if hov or esperando else LINE, false, 1.0)
			UI.text_serif(g, label, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 4.0), 11, Color(1.0, 0.95, 0.82), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 1)
	var fy := TOPO + CTRL.ACOES.size() * LINHA + 12.0
	var msg := aviso if aviso != "" and Time.get_ticks_msec() - aviso_t < 4000 else ""
	if capturando():
		msg = "Aperte a nova tecla/botão para \"%s\"  ·  ESC cancela" % _nome(espera)
	if msg != "":
		UI.text(g, msg, Vector2(PANEL.position.x, fy), 12, Color(1.0, 0.86, 0.5), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, true)
	# Acompanhar o fim da dica de zoom mesmo quando o idioma muda.
	var fixas := "Fixas: ESC / START pausa  ·  ENTER chat  ·  ALT + skill em você  ·  ALT + clique ping  ·  rodinha zoom"
	UI.text(g, fixas, Vector2(PANEL.position.x, fy + 18), 9, Color(0.65, 0.68, 0.8), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x)
	var largura := ThemeDB.fallback_font.get_string_size(UI.IDIOMA.t(fixas), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var x_roda := PANEL.get_center().x + largura * 0.5 + 6.0
	var icone := Rect2(x_roda, fy + 7.0, 12.0, 16.0)
	g.draw_texture_rect(SCROLL_CIMA, icone, false)
	icone.position.x += 14.0
	g.draw_texture_rect(SCROLL_BAIXO, icone, false)
	UI.text(g, "Controle: analógico esquerdo anda, direito mira  ·  nos menus o analógico mexe a setinha e A clica", Vector2(PANEL.position.x, fy + 31), 9, Color(0.65, 0.68, 0.8), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x)
	for b in botoes():
		C.botao(g, b[0], b[2], mp, "comum", true, 14)


static func _nome(id: String) -> String:
	for a in CTRL.ACOES:
		if a[0] == id:
			return a[1]
	return id
