extends RefCounted
# Escolha de herói no Dojo (tecla H), no padrão visual do hub: nome e skills à esquerda, arte no centro,
# fileira de retratos embaixo. Clique num retrato para ver; de novo, ENTER ou o botão para trocar. H ou ESC fecha.

const UI := preload("res://interface/ui.gd")
const SPL := preload("res://interface/splash.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const TILE := 66.0


static func tile_rect(g, i: int) -> Rect2:
	var n: int = g.ORDER.size()
	var w := n * TILE + (n - 1) * 8.0
	return Rect2(480.0 - w * 0.5 + i * (TILE + 8.0), 452.0, TILE, TILE)


static func confirm_rect() -> Rect2:
	return Rect2(380, 532, 200, 40)


static func open(g) -> void:
	g.pick_open = true
	g.pick_sel = g.my_cls
	g.pick_t = 0.0
	if g.P.size() > 0:
		g.P[0].aim = ""
	g.sfx.play("select")


static func close(g) -> void:
	g.pick_open = false


static func confirm(g) -> void:
	if g.pick_sel != g.my_cls:
		g.swap_hero(g.pick_sel)
	g.sfx.play("lockin")
	close(g)


static func choose(g, cls: String) -> void:
	if cls == g.pick_sel:
		confirm(g)
		return
	g.pick_sel = cls
	g.pick_t = 0.0
	g.sfx.play("click")


static func click(g, mp: Vector2) -> void:
	for i in range(g.ORDER.size()):
		if tile_rect(g, i).has_point(mp):
			choose(g, g.ORDER[i])
			return
	if confirm_rect().has_point(mp):
		confirm(g)


static func key(g, code: int) -> void:
	match code:
		KEY_H, KEY_ESCAPE:
			close(g)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			confirm(g)
		KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT:
			var d := -1 if code in [KEY_A, KEY_LEFT] else 1
			var i: int = (g.ORDER.find(g.pick_sel) + d + g.ORDER.size()) % g.ORDER.size()
			choose(g, g.ORDER[i])
		_:
			var i := code - KEY_1
			if i >= 0 and i < g.ORDER.size():
				choose(g, g.ORDER[i])


static func draw(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	var cls: String = g.pick_sel
	var d: Dictionary = g.BAL.get(cls, {})
	var ease := 1.0 - pow(1.0 - clampf(g.pick_t / 0.25, 0.0, 1.0), 3.0)   # a arte entra deslizando
	# coordenadas de tela: a câmera do jogo tem zoom e posição próprios
	g.draw_set_transform_matrix(g.transform.affine_inverse())
	C.cortina(g, 0.86)
	C.nobre(g, TX.t("config.dojo.escolha"), Vector2(0, 46), E.T_TITULO, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	# arte grande no centro
	if not SPL.draw_rework(g, cls, 600.0 + (1.0 - ease) * 60.0, 436.0, 370.0, false, ease):
		var t: Texture2D = g.get_tex(cls, "idle")
		if t != null:
			var sz: Vector2 = t.get_size() * (360.0 / g.sprite_ref(cls, "idle"))
			g.draw_texture_rect(t, Rect2(600.0 - sz.x * 0.5, 436.0 - sz.y, sz.x, sz.y), false, Color(1, 1, 1, ease))
	# esquerda: nome, título e habilidades
	var x := 40.0
	C.nobre(g, str(d.get("heroi", cls)), Vector2(x, 128), E.T_NOME, E.MARFIM)
	C.texto(g, str(d.get("nome", "")), Vector2(x, 152), E.T_DESTAQUE, E.OURO)
	C.divisor(g, x, x + 320.0, 168.0)
	var sks: Dictionary = d.get("skills", {})
	var ordem := [["b", 0, "M1"], ["q", 1, "Q"], ["e", 2, "E"], ["s", 4, "SHIFT"], ["r", 3, "R"]]
	for i in range(ordem.size()):
		var it: Array = ordem[i]
		var caixa := Rect2(x, 184.0 + i * 46.0, 38, 38)
		C.placa(g, caixa, E.CAMPO, E.CAMPO, E.LINHA, 5.0)
		var arte: Texture2D = UI.arte_skill(g, cls, int(it[1]))
		if arte != null:
			g.draw_texture_rect(arte, caixa.grow(-3.0), false)
		else:
			UI.icon(g, int(it[1]), caixa.get_center(), E.OURO)
		C.texto(g, str(it[2]), Vector2(x + 50, caixa.get_center().y + 5), E.T_CORPO, E.OURO)
		C.texto(g, str(sks.get(it[0], {}).get("nome", "")), Vector2(x + 96, caixa.get_center().y + 5), E.T_DESTAQUE, E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 230.0)
	# fileira de retratos: o atual tem a etiqueta, o escolhido tem a borda dourada
	for i in range(g.ORDER.size()):
		var c: String = g.ORDER[i]
		var r := tile_rect(g, i)
		var sel: bool = c == cls
		var sobre := r.has_point(mp)
		UI.hov(g, r, sobre)
		C.placa(g, r.grow(3.0), E.CAMPO, E.CAMPO, E.OURO_CLARO if sel else (E.OURO if sobre else E.LINHA), E.CHANFRO, 2.0 if sel else 1.0)
		UI.portrait(g, c, r, false)
		if not sel and not sobre:
			g.draw_rect(r, Color(E.NOITE, 0.35))
		if c == g.my_cls:
			g.draw_rect(Rect2(r.position.x, r.end.y - 15.0, r.size.x, 15.0), Color(E.NOITE, 0.85))
			C.texto(g, TX.t("config.dojo.atual"), Vector2(r.position.x, r.end.y - 4.0), E.T_LEGENDA, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	C.botao(g, confirm_rect(), TX.t("config.dojo.trocar"), mp, "principal", true, E.T_SECAO)
	C.texto(g, TX.t("config.dojo.ajuda"), Vector2(0, 592), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, 960.0)
