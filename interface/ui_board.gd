extends RefCounted
# Placar (segure TAB), barra superior do 3x3 e feed de abates.

const UI := preload("res://interface/ui.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const BLUE := Color(0.35, 0.7, 1.0)
const RED := Color(1.0, 0.38, 0.35)


static func team_color(g, team: int) -> Color:
	return BLUE if team == g.P[0].team else RED


static func portrait(g, cls: String, r: Rect2, dim: bool = false) -> void:
	UI.portrait(g, cls, r, dim)


# ---------------------------------------------------------------- topo do 3x3
static func top_3x3(g) -> void:
	var need := int(g.gv("rounds_para_vencer_3x3", 3))
	var cx := 480.0
	g.draw_rect(Rect2(cx - 120, 8, 240, 62), Color(0.05, 0.05, 0.09, 0.85))
	g.draw_rect(Rect2(cx - 120, 8, 240, 62), GOLD, false, 2.0)
	UI.text(g, str(g.score[0]), Vector2(cx - 110, 50), 34, BLUE, HORIZONTAL_ALIGNMENT_CENTER, 80.0, true)
	UI.text(g, str(g.score[1]), Vector2(cx + 30, 50), 34, RED, HORIZONTAL_ALIGNMENT_CENTER, 80.0, true)
	UI.text(g, "ROUND %d" % maxi(1, g.rodada), Vector2(cx - 60, 34), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 120.0, true)
	UI.text(g, "%d vencem" % need, Vector2(cx - 60, 52), 10, Color(0.75, 0.78, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	# bolinhas de rounds vencidos
	for side in range(2):
		for i in range(need):
			var on: bool = i < g.score[side]
			var c := Vector2(cx - 100.0 + i * 14.0, 62.0) if side == 0 else Vector2(cx + 100.0 - i * 14.0, 62.0)
			g.draw_circle(c, 4.0, (BLUE if side == 0 else RED) if on else Color(0, 0, 0, 0.7))
	if g.zone_anim > 0.0 and g.zone_anim < 1.0 and int(g.gtime * 2.0) % 2 == 0:
		UI.text(g, "A ZONA ESTÁ FECHANDO", Vector2(0, 88), 13, Color(1, 0.5, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	# integrantes de cada time
	for side in range(2):
		var team: Array = g.P.filter(func(o): return o.team == side)
		for i in range(team.size()):
			var m = team[i]
			var x := (cx - 140.0 - (i + 1) * 92.0) if side == 0 else (cx + 140.0 + i * 92.0)
			var r := Rect2(x, 12, 30, 30)
			var dead: bool = m.hp <= 0.0
			portrait(g, m.cls, r, dead)
			if m == g.P[0]:
				g.draw_rect(r.grow(2.0), GOLD, false, 2.0)
			var hb := Rect2(x + 34, 16, 52, 7)
			g.draw_rect(hb.grow(1.0), Color(0, 0, 0, 0.7))
			if not dead:
				g.draw_rect(Rect2(hb.position, Vector2(hb.size.x * clampf(m.hp / m.maxhp, 0.0, 1.0), hb.size.y)), BLUE if side == 0 else RED)
			else:
				UI.text(g, "X", Vector2(x, 34), 16, Color(1, 0.4, 0.35), HORIZONTAL_ALIGNMENT_CENTER, 30.0, true)
			UI.text(g, m.pname, Vector2(x + 34, 36), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 56.0, true)
			UI.text(g, "%d/%d/%d" % [m.kills, m.deaths, m.assists], Vector2(x + 34, 48), 9, Color(0.8, 0.82, 0.9))


# ---------------------------------------------------------------- topo do todos contra todos
static func top_ffa(g) -> void:
	var cx := 480.0
	var me = g.P[0]
	var rk: int = g.ffa_rank(me)
	var total := int(g.ccfg("rodadas", 6))
	g.draw_rect(Rect2(cx - 130, 8, 260, 58), Color(0.05, 0.05, 0.09, 0.85))
	g.draw_rect(Rect2(cx - 130, 8, 260, 58), GOLD, false, 2.0)
	UI.text(g, "%dº" % rk, Vector2(cx - 126, 48), 32, GOLD if rk == 1 else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 70.0, true)
	var vivos: int = g.ffa_alive().size()
	UI.text(g, "ROUND %d/%d  ·  %d vivos" % [g.rodada, total, vivos], Vector2(cx - 56, 30), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 180.0, true)
	UI.text(g, "%d pontos  ·  %d rounds vencidos" % [me.pts, me.rwins], Vector2(cx - 56, 47), 10, Color(0.75, 0.78, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 180.0)
	# a zona fechando ao longo do round
	var k: float = clampf((1.0 - g.zone_k) / maxf(0.01, 1.0 - g.ccfg("zona_final", 0.1)), 0.0, 1.0)
	g.draw_rect(Rect2(cx - 50, 55, 170, 5), Color(0, 0, 0, 0.7))
	g.draw_rect(Rect2(cx - 50, 55, 170 * k, 5), Color(1, 0.4, 0.8))
	# os 3 primeiros (à esquerda)
	var order: Array = g.P.duplicate()
	order.sort_custom(func(a, b): return g.ffa_better(a, b))
	for i in range(mini(3, order.size())):
		var m = order[i]
		var y := 12.0 + i * 22.0
		var x := cx - 340.0
		var isme: bool = m == me
		g.draw_rect(Rect2(x, y, 200, 20), Color(0.12, 0.1, 0.05, 0.85) if isme else Color(0.05, 0.05, 0.09, 0.75))
		UI.text(g, "%d" % (i + 1), Vector2(x + 4, y + 15), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		portrait(g, m.cls, Rect2(x + 18, y + 2, 16, 16), m.hp <= 0.0)
		UI.text(g, m.pname, Vector2(x + 40, y + 15), 11, GOLD if isme else (Color(0.6, 0.6, 0.65) if m.hp <= 0.0 else Color.WHITE), HORIZONTAL_ALIGNMENT_LEFT, 110.0, true)
		if m == g.crown:
			preload("res://interface/ui_cards.gd").crown_mark(g, Vector2(x + 130, y + 10))
		UI.text(g, "%d pts" % m.pts, Vector2(x + 140, y + 15), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 56.0, true)
	if g.zone_anim > 0.0 and g.zone_anim < 1.0 and int(g.gtime * 2.0) % 2 == 0:
		UI.text(g, "A ZONA ESTÁ FECHANDO", Vector2(0, 104 if not g.evento.is_empty() else 86), 13, Color(1, 0.5, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	# cartas escolhidas (em cima da barra de baixo, à esquerda): ícone na cor da família, borda na cor da raridade
	const UIC := preload("res://interface/ui_cards.gd")
	for i in range(me.cards.size()):
		var cd: Dictionary = g.card_by_id(me.cards[i])
		var c := Vector2(24.0 + i * 26.0, 484.0)
		var col := UIC.rar_col(str(cd.get("raridade", "comum")))
		var fcol := UIC.fam_col(g, str(cd.get("familia", "")))
		g.draw_colored_polygon(UIC.chamfer(Rect2(c - Vector2(11, 11), Vector2(22, 22)), 4.0), Color(fcol.r * 0.18, fcol.g * 0.18, fcol.b * 0.18, 0.92))
		UIC.outline(g, UIC.chamfer(Rect2(c - Vector2(11, 11), Vector2(22, 22)), 4.0), col, 1.5)
		UIC.icon(g, str(cd.get("icone", "estrela")), c, 6.5, fcol.lightened(0.3))
	# evento do round (embaixo do topo)
	if not g.evento.is_empty():
		var ecol := UIC.arr_col(g.evento.get("cor", []), GOLD)
		var er := Rect2(cx - 110, 69, 220, 17)
		g.draw_rect(er, Color(ecol.r * 0.15, ecol.g * 0.15, ecol.b * 0.15, 0.85))
		g.draw_rect(er, Color(ecol, 0.7), false, 1.0)
		UIC.icon(g, str(g.evento.get("icone", "estrela")), er.position + Vector2(11, 9), 5.5, ecol)
		UI.text(g, str(g.evento.get("nome", "")).to_upper(), Vector2(er.position.x + 20, er.position.y + 13.5), 11, ecol.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT, er.size.x - 24.0)


# placar do todos contra todos: todo mundo numa lista só, com a build de cada um
static func board_ffa(g) -> void:
	const UIC := preload("res://interface/ui_cards.gd")
	var panel := Rect2(90, 50, 780, 500)
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0, 0, 0, 0.35))
	g.draw_rect(panel, Color(0.04, 0.045, 0.08, 0.95))
	g.draw_rect(panel, GOLD, false, 2.0)
	UI.text(g, "PLACAR  -  TODOS CONTRA TODOS", Vector2(panel.position.x, panel.position.y + 30), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, true)
	var order: Array = g.P.duplicate()
	order.sort_custom(func(a, b): return g.ffa_better(a, b))
	var rh := minf(42.0, 430.0 / maxf(1.0, order.size()))
	var y := panel.position.y + 48.0
	var hdr := {"PTS": 440.0, "ROUNDS": 495.0, "K": 545.0, "D": 590.0, "DANO": 650.0}
	for k in hdr:
		UI.text(g, k, Vector2(panel.position.x + hdr[k] - 30, y), 10, Color(0.8, 0.82, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	UI.text(g, "BUILD", Vector2(panel.position.x + 690, y), 10, Color(0.8, 0.82, 0.9))
	y += 8.0
	for i in range(order.size()):
		var m = order[i]
		var me: bool = m == g.P[0]
		var row := Rect2(panel.position.x + 14, y, panel.size.x - 28, rh - 4)
		g.draw_rect(row, Color(0.12, 0.1, 0.05, 0.9) if me else Color(0.08, 0.09, 0.13, 0.9))
		if me:
			g.draw_rect(row, GOLD, false, 1.5)
		var mid := y + rh * 0.5
		UI.text(g, "%dº" % (i + 1), Vector2(row.position.x + 6, mid + 5), 14, GOLD if i == 0 else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		var ps := rh - 10.0
		portrait(g, m.cls, Rect2(row.position.x + 40, y + 3, ps, ps), m.hp <= 0.0)
		UI.text(g, m.pname, Vector2(row.position.x + 48 + ps, mid + 5), 13, GOLD if me else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 230.0, true)
		var vals := {"PTS": str(m.pts), "ROUNDS": str(m.rwins), "K": str(m.kills), "D": str(m.deaths), "DANO": str(int(m.dmg_done))}
		for k in hdr:
			UI.text(g, vals[k], Vector2(panel.position.x + hdr[k] - 30, mid + 6), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 60.0, true)
		for j in range(m.cards.size()):
			var cd: Dictionary = g.card_by_id(m.cards[j])
			var col := UIC.rar_col(str(cd.get("raridade", "comum")))
			var c := Vector2(panel.position.x + 700 + j * 18.0, mid)
			g.draw_circle(c, 8.0, Color(col.r * 0.25, col.g * 0.25, col.b * 0.25))
			g.draw_arc(c, 8.0, 0.0, TAU, 16, col, 1.2)
			UIC.icon(g, str(cd.get("icone", "estrela")), c, 4.5, col.lightened(0.3))
		y += rh
	UI.text(g, "Segure TAB para ver o placar", Vector2(panel.position.x, panel.end.y - 8), 10, Color(0.7, 0.72, 0.82), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x)


# ---------------------------------------------------------------- feed de abates (canto direito)
static func feed(g) -> void:
	var y := 84.0
	for e in g.feed:
		var a := clampf(e["t"] * 2.0, 0.0, 1.0)
		var k = e["k"]
		var v = e["v"]
		var w := 300.0
		var x := 950.0 - w
		var involved: bool = k == g.P[0] or v == g.P[0]
		var row := Rect2(x, y, w, 30)
		g.draw_rect(row, Color(0.04, 0.04, 0.07, 0.8 * a))
		g.draw_rect(Rect2(row.position, Vector2(3, row.size.y)), Color(team_color(g, k.team) if k != null else Color.GRAY, a))
		if involved:
			g.draw_rect(row, Color(GOLD.r, GOLD.g, GOLD.b, a), false, 1.0)
		var kn: String = k.pname if k != null else "Arena"
		var kc: Color = team_color(g, k.team) if k != null else Color.GRAY
		var vc: Color = team_color(g, v.team)
		kc.a = a
		vc.a = a
		# quem abateu: retrato + nome (+ assistências)
		var kcls: String = str(e.get("kc", ""))
		if kcls != "":
			UI.portrait(g, kcls, Rect2(x + 6, y + 3, 24, 24), false, a)
		UI.text(g, kn + (" +%d" % e["a"] if e["a"] > 0 else ""), Vector2(x + 35, y + 19), 11, kc, HORIZONTAL_ALIGNMENT_LEFT, 92.0, true)
		# ícone da skill do golpe final (ou espadas cruzadas quando não dá para saber)
		var c := Vector2(x + w * 0.5, y + 15)
		var icol: Color = UI.CLS_COL.get(kcls, Color(0.8, 0.8, 0.85))
		g.draw_circle(c, 12.0, Color(0, 0, 0, 0.8 * a))
		g.draw_circle(c, 10.5, Color(icol.r * 0.3, icol.g * 0.3, icol.b * 0.3, a))
		g.draw_arc(c, 11.5, 0.0, TAU, 24, Color(icol, a), 1.5)
		var src: String = str(e.get("src", ""))
		var idx: int = ["b", "q", "e", "r", "s"].find(src)
		if idx >= 0:
			g.draw_set_transform_matrix(g.transform.affine_inverse() * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, c))
			UI.icon(g, idx, Vector2.ZERO, Color(icol.lightened(0.25), a))
			g.draw_set_transform_matrix(g.transform.affine_inverse())
		elif src == "zona":
			g.draw_arc(c, 6.0, 0.0, TAU, 16, Color(0.75, 0.45, 1.0, a), 2.0)
			g.draw_circle(c, 2.5, Color(0.75, 0.45, 1.0, a))
		elif src in ["espinhos", "queimar", "explosao"]:
			# abates das cartas: espinhos, queimadura e explosão ao cair
			var ic: String = {"espinhos": "espinho", "queimar": "chama", "explosao": "bomba"}[src]
			var cc: Color = {"espinhos": Color(0.55, 0.95, 0.55), "queimar": Color(1.0, 0.6, 0.25), "explosao": Color(1.0, 0.75, 0.35)}[src]
			preload("res://interface/ui_cards.gd").icon(g, ic, c, 6.5, Color(cc, a))
		else:
			g.draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), Color(1, 1, 1, a), 2.0)
			g.draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), Color(1, 1, 1, a), 2.0)
		# quem caiu: nome + retrato apagado com um X
		UI.text(g, v.pname, Vector2(c.x + 17, y + 19), 11, vc, HORIZONTAL_ALIGNMENT_RIGHT, w * 0.5 - 52.0, true)
		var vr := Rect2(x + w - 30, y + 3, 24, 24)
		UI.portrait(g, str(e.get("vc", v.cls)), vr, true, a)
		g.draw_line(vr.position + Vector2(5, 5), vr.end - Vector2(5, 5), Color(0.95, 0.25, 0.2, 0.85 * a), 2.0)
		g.draw_line(Vector2(vr.end.x - 5, vr.position.y + 5), Vector2(vr.position.x + 5, vr.end.y - 5), Color(0.95, 0.25, 0.2, 0.85 * a), 2.0)
		y += 34.0


# ---------------------------------------------------------------- placar (TAB)
static func board(g) -> void:
	if g.mode == "ffa":
		board_ffa(g)
		return
	var panel := Rect2(110, 86, 740, 410)
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0, 0, 0, 0.35))
	g.draw_rect(panel, Color(0.04, 0.045, 0.08, 0.95))
	g.draw_rect(panel, GOLD, false, 2.0)
	var title := ("PLACAR  -  3 x 3  (%d rounds vencem)" % int(g.gv("rounds_para_vencer_3x3", 3))) if g.mode == "3x3" else "PLACAR  -  1 x 1  (melhor de 3)"
	UI.text(g, title, Vector2(panel.position.x, panel.position.y + 32), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, true)
	var cols := {"K": 470.0, "D": 520.0, "A": 570.0, "KDA": 625.0, "DANO": 690.0}
	var y := panel.position.y + 62.0
	for team in [g.P[0].team, 1 - g.P[0].team]:
		var members: Array = g.P.filter(func(o): return o.team == team)
		members.sort_custom(func(a, b): return a.kills * 3 + a.assists > b.kills * 3 + b.assists)
		var col := team_color(g, team)
		var tk: int = g.score[team]
		var label := ("SEU TIME" if team == g.P[0].team else "INIMIGOS") + ("   %d rounds" % tk)
		g.draw_rect(Rect2(panel.position.x + 16, y, panel.size.x - 32, 24), Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.9))
		UI.text(g, label, Vector2(panel.position.x + 26, y + 17), 13, col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		for k in cols:
			UI.text(g, k, Vector2(panel.position.x + cols[k] - 30, y + 17), 11, Color(0.8, 0.82, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 60.0)
		y += 30.0
		for m in members:
			var row := Rect2(panel.position.x + 16, y, panel.size.x - 32, 40)
			var me: bool = m == g.P[0]
			g.draw_rect(row, Color(0.12, 0.1, 0.05, 0.9) if me else Color(0.08, 0.09, 0.13, 0.9))
			if me:
				g.draw_rect(row, GOLD, false, 1.5)
			portrait(g, m.cls, Rect2(row.position.x + 6, y + 4, 32, 32), m.hp <= 0.0)
			UI.text(g, m.pname + ("  <%s>" % m.title if m.title != "" else ""), Vector2(row.position.x + 48, y + 18), 14, GOLD if me else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 280.0, true)
			UI.text(g, g.CLS[m.cls]["name"], Vector2(row.position.x + 48, y + 33), 10, UI.CLS_COL[m.cls].lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, 280.0)
			var kda := float(m.kills + m.assists) / maxf(1.0, float(m.deaths))
			var vals := {"K": str(m.kills), "D": str(m.deaths), "A": str(m.assists), "KDA": "%.1f" % kda, "DANO": str(int(m.dmg_done))}
			for k in cols:
				UI.text(g, vals[k], Vector2(panel.position.x + cols[k] - 30, y + 26), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 60.0, true)
			y += 44.0
		y += 10.0
	UI.text(g, "Segure TAB para ver o placar", Vector2(panel.position.x, panel.end.y - 10), 10, Color(0.7, 0.72, 0.82), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x)
