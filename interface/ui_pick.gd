extends RefCounted
# Seleção de herói por cima da sala de treino (tecla H), no estilo da seleção de agentes de um FPS tático:
# nome enorme e habilidades à esquerda, arte grande no centro, fileira de retratos embaixo e botão CONFIRMAR.
# Clique num retrato (ou 1-4) para ver, clique de novo ou ENTER/CONFIRMAR para trocar. H ou ESC fecha.

const UI := preload("res://interface/ui.gd")
const UIH := preload("res://interface/ui_hub.gd")
const SPL := preload("res://interface/splash.gd")
const RED := Color(1.0, 0.27, 0.33)
const INK := Color(0.06, 0.1, 0.14)
const PALE := Color(0.93, 0.92, 0.88)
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


static func slant(g, r: Rect2, col: Color, sl: float = 10.0) -> void:
	g.draw_colored_polygon(PackedVector2Array([r.position + Vector2(sl, 0), Vector2(r.end.x, r.position.y),
		r.end - Vector2(sl, 0), Vector2(r.position.x, r.end.y)]), col)


static func draw(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	var cls: String = g.pick_sel
	var d: Dictionary = g.BAL.get(cls, {})
	var col: Color = UI.CLS_COL.get(cls, RED)
	var k := clampf(g.pick_t / 0.25, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - k, 3.0)
	# fundo: escurece o jogo e põe um gradiente frio com a cor do herói
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.03, 0.06, 0.09, 0.86))
	g.draw_polygon(PackedVector2Array([Vector2(-400, -300), Vector2(1360, -300), Vector2(1360, 900), Vector2(-400, 900)]),
		PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.22), Color(col.r, col.g, col.b, 0.05), Color(0, 0, 0, 0)]))
	# faixas diagonais atrás da arte
	for i in range(5):
		var x0 := 420.0 + i * 70.0 - (1.0 - ease) * 60.0
		g.draw_colored_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x0 + 26, 0), Vector2(x0 - 140, 600), Vector2(x0 - 166, 600)]),
			Color(col.r, col.g, col.b, 0.05 + 0.02 * i))
	# topo
	UI.text(g, "SALA DE TREINO", Vector2(0, 30), 11, Color(PALE.r, PALE.g, PALE.b, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	UI.text(g, "ESCOLHA SEU HERÓI", Vector2(0, 54), 22, PALE, HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	g.draw_rect(Rect2(440, 62, 80, 3), RED)
	# arte grande no centro (entra deslizando)
	var bob := sin(Time.get_ticks_msec() / 500.0) * 3.0
	var ax := 560.0 + (1.0 - ease) * 80.0
	# (desenhado em coordenadas de tela: a câmera do jogo tem zoom e posição próprios)
	var scr: Transform2D = g.transform.affine_inverse()
	g.draw_set_transform_matrix(scr * Transform2D(0.0, Vector2(1.0, 0.2), 0.0, Vector2(ax, 432)))
	g.draw_circle(Vector2.ZERO, 120.0, Color(0, 0, 0, 0.5))
	g.draw_set_transform_matrix(scr)
	if not SPL.draw_rework(g, cls, ax, 436.0 + bob, 370.0, false, ease):
		var t: Texture2D = g.get_tex(cls, "idle")
		if t != null:
			var sz: Vector2 = t.get_size() * (360.0 / g.sprite_ref(cls, "idle"))
			g.draw_texture_rect(t, Rect2(ax - sz.x * 0.5, 436.0 + bob - sz.y, sz.x, sz.y), false, Color(1, 1, 1, ease))
	# esquerda: nome, papel, frase e habilidades
	var lx := 40.0 - (1.0 - ease) * 40.0
	UI.text(g, str(d.get("papel", "")).to_upper(), Vector2(lx, 118), 12, RED, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, str(d.get("heroi", cls)).to_upper(), Vector2(lx - 2, 178), 64, Color(PALE.r, PALE.g, PALE.b, ease), HORIZONTAL_ALIGNMENT_LEFT, 460.0, true)
	UI.text(g, str(d.get("nome", "")), Vector2(lx, 200), 13, Color(0.75, 0.8, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 380.0)
	UI.text(g, str(d.get("frase", "")), Vector2(lx, 222), 11, Color(0.85, 0.87, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 340.0)
	var sks: Dictionary = d.get("skills", {})
	var order := [["b", 0, "M1"], ["q", 1, "Q"], ["e", 2, "E"], ["s", 4, "SHIFT"], ["r", 3, "R"]]
	for i in range(order.size()):
		var it: Array = order[i]
		var S: Dictionary = sks.get(it[0], {})
		var y := 246.0 + i * 38.0
		var box := Rect2(lx, y, 34, 34)
		g.draw_rect(box, Color(0, 0, 0, 0.45))
		g.draw_rect(box, RED if it[0] == "r" else Color(PALE.r, PALE.g, PALE.b, 0.5), false, 1.5)
		var arte: Texture2D = UI.arte_skill(g, cls, int(it[1]))
		if arte != null:
			g.draw_texture_rect(arte, box.grow(-2.0), false)
		else:
			UI.icon(g, int(it[1]), box.get_center(), col)
		UI.text(g, "%s  %s" % [it[2], str(S.get("nome", ""))], Vector2(lx + 44, y + 14), 12, PALE, HORIZONTAL_ALIGNMENT_LEFT, 300.0, true)
		UI.text(g, str(S.get("desc", "")), Vector2(lx + 44, y + 29), 9, Color(0.7, 0.75, 0.8), HORIZONTAL_ALIGNMENT_LEFT, 300.0)
	# maestria do herói (se tiver perfil)
	var hd: Dictionary = g.prof.get("heroes", {}).get(cls, {})
	var ml: Array = g.PRG.mastery_level(int(hd.get("mxp", 0)))
	UI.text(g, "MAESTRIA %d · %s" % [ml[0], ml[1]], Vector2(lx, 448), 10, Color(0.94, 0.7, 0.29), HORIZONTAL_ALIGNMENT_LEFT, 200.0, true)
	# fileira de retratos
	for i in range(g.ORDER.size()):
		var c: String = g.ORDER[i]
		var r := tile_rect(g, i)
		var sel: bool = c == cls
		var cur: bool = c == g.my_cls
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		g.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.6))
		UIH.portrait(g, c, r, false)
		if not sel:
			g.draw_rect(r, Color(0.03, 0.06, 0.09, 0.0 if hov else 0.35))
		g.draw_rect(r.grow(1.0), PALE if sel else (Color(PALE.r, PALE.g, PALE.b, 0.6) if hov else Color(0.3, 0.35, 0.4)), false, 3.0 if sel else 1.5)
		if sel:
			g.draw_rect(Rect2(r.position.x, r.end.y + 4.0, r.size.x, 3.0), RED)
		if cur:
			g.draw_rect(Rect2(r.position.x, r.position.y, 26, 12), RED)
			UI.text(g, "ATUAL", Vector2(r.position.x, r.position.y + 10), 7, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 26.0)
		UI.text(g, str(i + 1), Vector2(r.end.x - 14, r.end.y - 4), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 12.0, true)
	# botão confirmar
	var cr := confirm_rect()
	var hc := cr.has_point(mp)
	slant(g, cr, RED.lightened(0.15) if hc else RED, 12.0)
	UI.text(g, "CONFIRMAR", Vector2(cr.position.x, cr.position.y + 27), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)
	UI.text(g, "clique 2x no retrato ou ENTER  ·  1-4 / A D escolhem  ·  H ou ESC fecha", Vector2(0, 592), 9, Color(0.7, 0.75, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
