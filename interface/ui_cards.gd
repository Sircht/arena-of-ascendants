extends RefCounted
# Escolha de carta do TODOS CONTRA TODOS: no começo de cada rodada aparecem 3 cartas; a escolhida entra na build.
# Clique numa carta (ou 1, 2, 3). R sorteia de novo (poucas vezes por partida). O jogo fica parado enquanto isso.

const UI := preload("res://interface/ui.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const CW := 210.0
const CH := 290.0


static func rar_col(r: String) -> Color:
	match r:
		"rara":
			return Color(0.72, 0.45, 1.0)
		"lendaria":
			return Color(1.0, 0.76, 0.25)
	return Color(0.55, 0.78, 1.0)


static func rar_name(r: String) -> String:
	return {"comum": "COMUM", "rara": "RARA", "lendaria": "LENDÁRIA"}.get(r, r.to_upper())


static func card_rect(g, i: int) -> Rect2:
	var n: int = g.card_opts.size()
	var w := n * CW + (n - 1) * 26.0
	return Rect2(480.0 - w * 0.5 + i * (CW + 26.0), 120.0, CW, CH)


static func reroll_rect() -> Rect2:
	return Rect2(390, 440, 180, 34)


static func click(g, mp: Vector2) -> void:
	for i in range(g.card_opts.size()):
		if card_rect(g, i).has_point(mp):
			g.choose_card(i)
			return
	if reroll_rect().has_point(mp):
		g.reroll_cards()


static func key(g, code: int) -> void:
	match code:
		KEY_1, KEY_2, KEY_3:
			g.choose_card(code - KEY_1)
		KEY_R:
			g.reroll_cards()


# ícones simples desenhados com formas (sem precisar de arte)
static func icon(g, kind: String, c: Vector2, s: float, col: Color) -> void:
	var dark := Color(0, 0, 0, 0.5)
	match kind:
		"espada":
			g.draw_line(c + Vector2(-s, s), c + Vector2(s * 0.8, -s * 0.8), col, s * 0.28)
			g.draw_line(c + Vector2(-s * 0.55, s * 0.15), c + Vector2(-s * 0.15, s * 0.55), col, s * 0.22)
			g.draw_circle(c + Vector2(-s, s), s * 0.16, col)
		"escudo":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(s * 0.8, -s * 0.8), c + Vector2(s * 0.7, s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.7, s * 0.2)]), col)
			g.draw_line(c + Vector2(0, -s * 0.6), c + Vector2(0, s * 0.7), dark, 3.0)
		"bota":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.4, -s), c + Vector2(s * 0.2, -s), c + Vector2(s * 0.2, s * 0.3), c + Vector2(s, s * 0.5), c + Vector2(s, s * 0.9), c + Vector2(-s * 0.4, s * 0.9)]), col)
			for k in range(3):
				g.draw_line(c + Vector2(-s * 1.4, -s * 0.5 + k * s * 0.5), c + Vector2(-s * 0.7, -s * 0.5 + k * s * 0.5), col, 2.0)
		"relogio":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s), c + Vector2(s * 0.7, -s), c + Vector2(0, 0)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, s), c + Vector2(s * 0.7, s), c + Vector2(0, 0)]), col.darkened(0.25))
			g.draw_line(c + Vector2(-s * 0.85, -s), c + Vector2(s * 0.85, -s), col, 3.0)
			g.draw_line(c + Vector2(-s * 0.85, s), c + Vector2(s * 0.85, s), col, 3.0)
		"gota", "coracao":
			if kind == "gota":
				g.draw_circle(c + Vector2(0, s * 0.3), s * 0.65, col)
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.6, s * 0.1), c + Vector2(-s * 0.6, s * 0.1)]), col)
			else:
				g.draw_circle(c + Vector2(-s * 0.4, -s * 0.2), s * 0.48, col)
				g.draw_circle(c + Vector2(s * 0.4, -s * 0.2), s * 0.48, col)
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.86, 0), c + Vector2(s * 0.86, 0), c + Vector2(0, s)]), col)
		"folha":
			g.draw_set_transform_matrix(g.transform.affine_inverse() * Transform2D(-0.6, Vector2(0.55, 1.0), 0.0, c))
			g.draw_circle(Vector2.ZERO, s, col)
			g.draw_set_transform_matrix(g.transform.affine_inverse())
			g.draw_line(c + Vector2(-s * 0.6, s * 0.8), c + Vector2(s * 0.5, -s * 0.7), dark, 2.0)
		"raio":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s), c + Vector2(-s * 0.6, s * 0.15), c + Vector2(0, s * 0.15), c + Vector2(-s * 0.2, s), c + Vector2(s * 0.6, -s * 0.15), c + Vector2(0, -s * 0.15)]), col)
		"olho":
			g.draw_set_transform_matrix(g.transform.affine_inverse() * Transform2D(0.0, Vector2(1.0, 0.55), 0.0, c))
			g.draw_circle(Vector2.ZERO, s, col)
			g.draw_set_transform_matrix(g.transform.affine_inverse())
			g.draw_circle(c, s * 0.4, dark)
			g.draw_circle(c, s * 0.18, Color.WHITE)
		"caveira":
			g.draw_circle(c + Vector2(0, -s * 0.15), s * 0.75, col)
			g.draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.35), Vector2(s * 0.8, s * 0.5)), col)
			g.draw_circle(c + Vector2(-s * 0.3, -s * 0.15), s * 0.2, dark)
			g.draw_circle(c + Vector2(s * 0.3, -s * 0.15), s * 0.2, dark)
		"espinho":
			for k in range(8):
				var a := TAU * k / 8.0
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a), sin(a)) * s, c + Vector2(cos(a + 0.35), sin(a + 0.35)) * s * 0.4, c + Vector2(cos(a - 0.35), sin(a - 0.35)) * s * 0.4]), col)
			g.draw_circle(c, s * 0.42, col)
		"seta":
			g.draw_line(c + Vector2(-s, s * 0.6), c + Vector2(s * 0.6, -s * 0.5), col, s * 0.16)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s, -s * 0.8), c + Vector2(s * 0.2, -s * 0.6), c + Vector2(s * 0.75, -s * 0.05)]), col)
			g.draw_line(c + Vector2(-s, s * 0.6), c + Vector2(-s * 0.7, s), col, 3.0)
		"circulo":
			g.draw_circle(c, s * 0.9, Color(col.r, col.g, col.b, 0.5))
			g.draw_circle(c + Vector2(-s * 0.3, -s * 0.3), s * 0.25, Color(1, 1, 1, 0.8))
			g.draw_arc(c, s * 0.9, 0.0, TAU, 32, col, 3.0)
		_:
			# estrela
			var pts := PackedVector2Array()
			for k in range(10):
				var a := -PI * 0.5 + TAU * k / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * (s if k % 2 == 0 else s * 0.42))
			g.draw_colored_polygon(pts, col)


static func draw(g) -> void:
	g.draw_set_transform_matrix(g.transform.affine_inverse())
	var t: float = g.card_t
	var a := clampf(t * 4.0, 0.0, 1.0)
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.02, 0.02, 0.06, 0.78 * a))
	var mp: Vector2 = g.get_global_mouse_position()
	UI.text(g, "RODADA %d" % g.rodada, Vector2(0, 62), 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	UI.text(g, "ESCOLHA UMA CARTA", Vector2(0, 88), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	var left := maxf(0.0, g.ccfg("segundos_para_escolher", 15.0) - t)
	g.draw_rect(Rect2(380, 98, 200, 4), Color(1, 1, 1, 0.15))
	g.draw_rect(Rect2(380, 98, 200 * left / maxf(1.0, g.ccfg("segundos_para_escolher", 15.0)), 4), GOLD)
	for i in range(g.card_opts.size()):
		var c: Dictionary = g.card_opts[i]
		var r := card_rect(g, i)
		# entra de baixo, uma depois da outra
		var k := clampf((g.card_anim - i * 0.08) * 4.0, 0.0, 1.0)
		r.position.y += (1.0 - k) * 60.0
		var chosen: bool = g.card_pick == i
		var faded: bool = g.card_pick >= 0 and not chosen
		var hover: bool = r.has_point(mp) and g.card_pick < 0
		if hover:
			r = r.grow(6.0)
		if chosen:
			r = r.grow(10.0 * minf(1.0, g.card_anim * 5.0))
		var rar := str(c.get("raridade", "comum"))
		var col := rar_col(rar)
		var al := k * (0.25 if faded else 1.0)
		g.draw_rect(r, Color(0.07, 0.07, 0.12, 0.97 * al))
		# faixa de cor da raridade no topo
		g.draw_rect(Rect2(r.position, Vector2(r.size.x, 54)), Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, al))
		if rar == "lendaria":
			var sh := fposmod(Time.get_ticks_msec() / 900.0, 1.6) - 0.3
			var sx := r.position.x + sh * r.size.x
			g.draw_colored_polygon(PackedVector2Array([Vector2(sx, r.position.y), Vector2(sx + 26, r.position.y), Vector2(sx - 30, r.end.y), Vector2(sx - 56, r.end.y)]), Color(1, 0.95, 0.7, 0.08 * al))
		g.draw_rect(r, Color(col.r, col.g, col.b, al), false, 4.0 if hover or chosen else 2.0)
		UI.text(g, rar_name(rar), Vector2(r.position.x, r.position.y + 20), 11, Color(col.r, col.g, col.b, al), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
		UI.text(g, str(c.get("nome", "")), Vector2(r.position.x + 8, r.position.y + 44), 17, Color(1, 1, 1, al), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, true)
		var ic := Vector2(r.get_center().x, r.position.y + 122)
		g.draw_circle(ic, 46.0, Color(col.r * 0.2, col.g * 0.2, col.b * 0.2, al))
		g.draw_arc(ic, 46.0, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.6 * al), 2.0)
		icon(g, str(c.get("icone", "estrela")), ic, 26.0, Color(col.lightened(0.3).r, col.lightened(0.3).g, col.lightened(0.3).b, al))
		g.draw_multiline_string(ThemeDB.fallback_font, Vector2(r.position.x + 14, r.position.y + 196), str(c.get("desc", "")),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 28, 14, -1, Color(0.9, 0.9, 0.95, al))
		UI.text(g, str(i + 1), Vector2(r.position.x, r.end.y - 12), 13, Color(0.7, 0.72, 0.85, al), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	# rolar de novo
	if g.card_pick < 0:
		var rr := reroll_rect()
		var ok: bool = g.card_rolls > 0
		var hv: bool = rr.has_point(mp) and ok
		g.draw_rect(rr, Color(0.16, 0.14, 0.08, 0.95) if hv else Color(0.08, 0.08, 0.12, 0.95))
		g.draw_rect(rr, GOLD if ok else Color(0.3, 0.3, 0.38), false, 2.0)
		UI.text(g, "SORTEAR DE NOVO (R)  x%d" % g.card_rolls, Vector2(rr.position.x, rr.position.y + 22), 12, Color.WHITE if ok else Color(0.5, 0.5, 0.58), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, true)
	# build atual
	var me = g.P[0]
	if me.cards.size() > 0:
		UI.text(g, "SUA BUILD", Vector2(0, 500), 11, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
		var n: int = me.cards.size()
		var w := n * 120.0 - 8.0
		for i in range(n):
			var cd: Dictionary = g.card_by_id(me.cards[i])
			var cr := Rect2(480.0 - w * 0.5 + i * 120.0, 510, 112, 26)
			var cc := rar_col(str(cd.get("raridade", "comum")))
			g.draw_rect(cr, Color(cc.r * 0.25, cc.g * 0.25, cc.b * 0.25, 0.95))
			g.draw_rect(cr, cc, false, 1.5)
			icon(g, str(cd.get("icone", "estrela")), cr.position + Vector2(14, 13), 8.0, cc.lightened(0.3))
			UI.text(g, str(cd.get("nome", "")), Vector2(cr.position.x + 26, cr.position.y + 17), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 84.0)
