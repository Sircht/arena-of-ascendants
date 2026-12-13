extends RefCounted
# Placar (segure TAB), barra superior do 3x3 e feed de abates.

const UI := preload("res://interface/ui.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const BLUE := Color(0.35, 0.7, 1.0)
const RED := Color(1.0, 0.38, 0.35)
const NAVY := Color(0.03, 0.07, 0.14, 0.94)   # azul-marinho da folha de elementos do Chat
const SELOS := [preload("res://assets/ui/hud/selo_1.png"), preload("res://assets/ui/hud/selo_2.png"), preload("res://assets/ui/hud/selo_3.png")]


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
	var resta3 := maxi(0, int(ceil(g.zone_manager.tempo_maximo_round - g.rodada_t)))
	UI.text(g, "ROUND %d  ·  %d:%02d" % [maxi(1, g.rodada), resta3 / 60, resta3 % 60], Vector2(cx - 60, 34), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 120.0, true)
	UI.text(g, "%d vencem" % need, Vector2(cx - 60, 52), 10, Color(0.75, 0.78, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	# bolinhas de rounds vencidos
	for side in range(2):
		for i in range(need):
			var on: bool = i < g.score[side]
			var c := Vector2(cx - 100.0 + i * 14.0, 62.0) if side == 0 else Vector2(cx + 100.0 - i * 14.0, 62.0)
			g.draw_circle(c, 4.0, (BLUE if side == 0 else RED) if on else Color(0, 0, 0, 0.7))
	if g.zone_anim > 0.0 and g.zone_anim < 1.0 and int(g.gtime * 2.0) % 2 == 0:
		UI.text(g, "ZONA FECHANDO · FECHA A ZERO AOS 90S", Vector2(0, 88), 13, Color(1, 0.5, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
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
static func _capsula(g, r: Rect2, fundo: Color, borda: Color, corte := 10.0) -> void:
	const UIC := preload("res://interface/ui_cards.gd")
	var pts := UIC.chamfer(r, corte)
	g.draw_colored_polygon(pts, fundo)
	UIC.outline(g, pts, borda, 1.2)


static func _pilula(g, r: Rect2, fundo: Color, borda: Color, raio := 20.0, espessura := 1.5) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.border_color = borda
	sb.set_border_width_all(int(espessura))
	sb.set_corner_radius_all(int(raio))
	sb.anti_aliasing = true
	g.draw_style_box(sb, r)


static func _divisor(g, x: float, r: Rect2) -> void:
	g.draw_line(Vector2(x, r.position.y + 9), Vector2(x, r.end.y - 9), Color(GOLD, 0.45), 1.2)


# HUD de topo montada da folha de elementos aprovada: cápsula única azul-marinho e
# dourada com top 3 (selos recortados), round, vivos, relógio e pílula da zona.
# Todo texto é dinâmico, nada de nome ou número embutido em imagem.
static func top_ffa(g) -> void:
	var cx := 480.0
	var me = g.P[0]
	var rk: int = g.ffa_rank(me)
	var total := int(g.ccfg("rodadas", 6))
	var vivos: int = g.ffa_alive().size()
	var resta := maxi(0, int(ceil(g.zone_manager.tempo_maximo_round - g.rodada_t)))
	var painel := Rect2(cx - 425, 8, 850, 46)
	_pilula(g, painel, NAVY, Color(GOLD, 0.9), 23.0, 1.6)
	g.draw_line(Vector2(painel.position.x + 30, painel.position.y + 3), Vector2(painel.end.x - 30, painel.position.y + 3), Color(1, 1, 1, 0.13), 1.0)
	# top 3 dentro da cápsula, selo recortado da folha + nome e pontos dinâmicos
	var order: Array = g.ffa_lados()
	var eu_no_top := false
	for i in range(mini(3, order.size())):
		var m = order[i]
		var x := painel.position.x + 14.0 + i * 158.0
		var isme: bool = m.team == me.team
		eu_no_top = eu_no_top or isme
		if isme:
			_pilula(g, Rect2(x - 4, painel.position.y + 6, 152, 34), Color(GOLD, 0.20), Color(GOLD, 0.65), 17.0, 1.0)
		g.draw_texture_rect(SELOS[i], Rect2(x, painel.position.y + 8, 30, 30), false, Color(1, 1, 1, 0.45) if m.hp <= 0.0 else Color.WHITE)
		UI.text(g, g.ffa_nome(m).to_upper(), Vector2(x + 36, painel.position.y + 29), 14, GOLD if isme else (Color(0.6, 0.62, 0.68) if m.hp <= 0.0 else Color.WHITE), HORIZONTAL_ALIGNMENT_LEFT, 72.0, true)
		if g.crown != null and g.crown.team == m.team:
			preload("res://interface/ui_cards.gd").crown_mark(g, Vector2(x + 116, painel.position.y + 16))
		UI.text(g, str(g.ffa_pts(m)), Vector2(x + 104, painel.position.y + 30), 17, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 40.0, true)
	var x := painel.position.x + 492.0
	_divisor(g, x - 8, painel)
	UI.text(g, "ROUND %d/%d" % [g.rodada, total], Vector2(x, painel.position.y + 22), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 86.0, true)
	for i in range(total):
		var c := Vector2(x + 6 + i * 13.0, painel.position.y + 34)
		if i < g.rodada - 1:
			g.draw_circle(c, 4.0, GOLD)
		else:
			g.draw_arc(c, 4.0, 0, TAU, 20, Color(GOLD, 0.8), 1.2)
	x += 92.0
	_divisor(g, x - 8, painel)
	# ícone de vivos: duas silhuetas simples
	var ic := Vector2(x + 8, painel.get_center().y)
	g.draw_circle(ic + Vector2(-4, -6), 4.5, Color.WHITE)
	g.draw_circle(ic + Vector2(6, -6), 4.5, Color(1, 1, 1, 0.75))
	g.draw_circle(ic + Vector2(-4, 7), 7.0, Color.WHITE)
	g.draw_circle(ic + Vector2(7, 7), 7.0, Color(1, 1, 1, 0.75))
	g.draw_rect(Rect2(ic + Vector2(-12, 7), Vector2(26, 8)), NAVY)
	UI.text(g, "VIVOS %d" % vivos, Vector2(x + 24, painel.position.y + 29), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 74.0, true)
	x += 104.0
	_divisor(g, x - 8, painel)
	UI.text(g, "%d:%02d" % [resta / 60, resta % 60], Vector2(x, painel.position.y + 30), 17, Color(1.0, 0.55, 0.72) if resta <= 15 else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 52.0, true)
	# pílula da zona à direita, vermelha fechando, apagada aberta
	var fechando: bool = g.zone_anim > 0.0 and g.zone_anim < 1.0
	var pulso := 0.82 + 0.18 * sin(g.gtime * 5.0) if fechando else 1.0
	var zona := Rect2(painel.end.x - 132, painel.position.y + 7, 120, 32)
	_pilula(g, zona, Color(0.62, 0.10, 0.12, pulso) if fechando or resta <= 30 else Color(0.30, 0.08, 0.10, 0.9), Color(GOLD, 0.85), 16.0, 1.2)
	UI.text(g, "ZONA %d:%02d" % [resta / 60, resta % 60], Vector2(zona.position.x, zona.position.y + 22), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, zona.size.x, true)
	# sua posição quando fora do top 3, pílula curta embaixo da cápsula
	if not eu_no_top:
		var meu := Rect2(cx - 110, painel.end.y + 5, 220, 24)
		_pilula(g, meu, Color(NAVY, 0.92), Color(GOLD, 0.7), 12.0, 1.0)
		UI.text(g, "#%d  %s  ·  %d pts" % [rk, g.ffa_nome(me), g.ffa_pts(me)], Vector2(meu.position.x, meu.position.y + 17), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER, meu.size.x, true)
	const UIC := preload("res://interface/ui_cards.gd")
	if not g.evento.is_empty():
		var ecol := UIC.arr_col(g.evento.get("cor", []), GOLD)
		var er := Rect2(cx - 110, painel.end.y + (34 if not eu_no_top else 5), 220, 22)
		_pilula(g, er, Color(ecol.r * 0.15, ecol.g * 0.15, ecol.b * 0.15, 0.92), Color(ecol, 0.8), 11.0, 1.0)
		UIC.icon(g, str(g.evento.get("icone", "estrela")), er.position + Vector2(14, 11), 5.5, ecol)
		UI.text(g, str(g.evento.get("nome", "")).to_upper(), Vector2(er.position.x + 24, er.position.y + 15), 11, ecol.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT, er.size.x - 28.0, true)


# placar do todos contra todos: todo mundo numa lista só, com a build de cada um
static func board_ffa(g) -> void:
	const UIC := preload("res://interface/ui_cards.gd")
	var panel := Rect2(90, 50, 780, 500)
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0, 0, 0, 0.35))
	g.draw_rect(panel, Color(0.04, 0.045, 0.08, 0.95))
	g.draw_rect(panel, GOLD, false, 2.0)
	UI.text(g, "PLACAR  -  DUPLAS" if g.ffa_duplas else "PLACAR  -  TODOS CONTRA TODOS", Vector2(panel.position.x, panel.position.y + 30), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, true)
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
		if g.ffa_duplas:
			g.draw_rect(Rect2(row.position, Vector2(3, row.size.y)), team_color(g, m.team))   # azul = sua dupla
		UI.text(g, "%dº" % (g.ffa_rank(m) if g.ffa_duplas else i + 1), Vector2(row.position.x + 6, mid + 5), 14, GOLD if i == 0 else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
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
			UIC.icon_carta(g, cd, c, 4.5, col.lightened(0.3))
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
		# último golpe do round: linha dourada e selo "ÚLTIMO GOLPE" do lado de fora
		var fim: bool = e.get("fim", false)
		if fim:
			g.draw_rect(row, Color(GOLD.r, GOLD.g, GOLD.b, 0.18 * a))
			g.draw_rect(row, Color(GOLD.r, GOLD.g, GOLD.b, a), false, 2.0)
			UI.text(g, "ÚLTIMO GOLPE", Vector2(x - 110, y + 19), 10, Color(GOLD.r, GOLD.g, GOLD.b, a), HORIZONTAL_ALIGNMENT_RIGHT, 104.0, true)
		var kn: String = k.pname if k != null else "Arena"
		var kc: Color = team_color(g, k.team) if k != null else Color.GRAY
		var vc: Color = team_color(g, v.team)
		kc.a = a
		vc.a = a
		# quem abateu: retrato + nome (+ assistências)
		var kcls: String = str(e.get("kc", ""))
		if kcls != "":
			UI.portrait(g, kcls, Rect2(x + 6, y + 3, 24, 24), false, a)
		var src: String = str(e.get("src", ""))
		var skn := nome_golpe(g, kcls, src)
		UI.text(g, kn + (" +%d" % e["a"] if e["a"] > 0 else ""), Vector2(x + 35, y + (14 if skn != "" else 19)), 11, kc, HORIZONTAL_ALIGNMENT_LEFT, 92.0, true)
		# com qual habilidade (nome vem de data/balance.json, skills.<tecla>.nome)
		if skn != "":
			UI.text(g, skn, Vector2(x + 35, y + 26), 9, Color(0.78, 0.8, 0.88, a), HORIZONTAL_ALIGNMENT_LEFT, 92.0)
		# ícone da skill do golpe final (ou espadas cruzadas quando não dá para saber)
		var c := Vector2(x + w * 0.5, y + 15)
		var icol: Color = UI.CLS_COL.get(kcls, Color(0.8, 0.8, 0.85))
		g.draw_circle(c, 12.0, Color(0, 0, 0, 0.8 * a))
		g.draw_circle(c, 10.5, Color(icol.r * 0.3, icol.g * 0.3, icol.b * 0.3, a))
		g.draw_arc(c, 11.5, 0.0, TAU, 24, Color(icol, a), 1.5)
		var idx: int = ["b", "q", "e", "r", "s"].find(src)
		if idx >= 0:
			g.draw_set_transform_matrix(g.transform.affine_inverse() * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, c))
			UI.icon(g, idx, Vector2.ZERO, Color(icol.lightened(0.25), a))
			g.draw_set_transform_matrix(g.transform.affine_inverse())
		elif src == "zona":
			g.draw_arc(c, 6.0, 0.0, TAU, 16, Color(0.75, 0.45, 1.0, a), 2.0)
			g.draw_circle(c, 2.5, Color(0.75, 0.45, 1.0, a))
		elif src in ["espinhos", "queimar", "explosao", "meteoro"]:
			# abates das cartas: espinhos, queimadura, explosão ao cair e meteoro (evento)
			var ic: String = {"espinhos": "espinho", "queimar": "chama", "explosao": "bomba", "meteoro": "sol"}[src]
			var cc: Color = {"espinhos": Color(0.55, 0.95, 0.55), "queimar": Color(1.0, 0.6, 0.25), "explosao": Color(1.0, 0.75, 0.35), "meteoro": Color(1.0, 0.5, 0.2)}[src]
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


# nome da habilidade que deu o abate ("" quando não dá para saber)
static func nome_golpe(g, cls: String, src: String) -> String:
	if src == "zona":
		return "Zona"
	if src == "espinhos":
		return "Espinhos"
	if src == "meteoro":
		return "Meteoro"
	if cls == "" or src == "":
		return ""
	return str(g.BAL.get(cls, {}).get("skills", {}).get(src, {}).get("nome", ""))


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


# ---------------------------------------------------------------- pódio do todos contra todos (fim de partida)
# Os 3 primeiros sobem no pódio com a build de cada um; embaixo, destaques da partida e a sua build.
# Tempo na tela: cartas.json "segundos_no_podio" (ESPAÇO pula).
static func podio_ffa(g) -> void:
	const UIC := preload("res://interface/ui_cards.gd")
	var CREAM := Color(0.98, 0.93, 0.8)
	var TEAL := Color(0.3, 0.83, 0.85)
	var total: float = g.ccfg("segundos_no_podio", 8.0)
	var t: float = total - g.msg_t
	var a := clampf(t * 3.0, 0.0, 1.0)
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.01, 0.035, 0.045, 0.86 * a))
	# faixa de cima quase opaca: esconde o placar do topo atrás do título
	g.draw_rect(Rect2(-400, -300, 1760, 370), Color(0.01, 0.035, 0.045, 0.95 * a))
	g.draw_polygon(PackedVector2Array([Vector2(-400, 70), Vector2(1360, 70), Vector2(1360, 130), Vector2(-400, 130)]),
		PackedColorArray([Color(0.01, 0.035, 0.045, 0.95 * a), Color(0.01, 0.035, 0.045, 0.95 * a), Color(0.01, 0.035, 0.045, 0.0), Color(0.01, 0.035, 0.045, 0.0)]))
	UI.embers(g, Time.get_ticks_msec() / 1000.0, 40)
	var order: Array = g.ffa_lados()   # em duplas, um degrau por dupla
	var me = g.P[0]
	var rk: int = g.ffa_rank(me)
	UI.title(g, "FIM DE PARTIDA", Vector2(0, 58), 36, Color(CREAM, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	var sub := ("SUA DUPLA VENCEU!" if g.ffa_duplas else "VOCÊ VENCEU!") if rk == 1 else ("SUA DUPLA FICOU EM %dº DE %d" if g.ffa_duplas else "VOCÊ FICOU EM %dº DE %d") % [rk, g.ffa_times()]
	UI.text(g, sub, Vector2(0, 82), 16, Color(GOLD if rk <= 3 else TEAL, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	# pódio: 2º à esquerda, 1º no meio, 3º à direita
	var lugares := [[1, 220.0, 84.0], [0, 400.0, 120.0], [2, 580.0, 60.0]]   # [posição no ranking, x, altura do degrau]
	var base_y := 392.0
	for L in lugares:
		var i: int = L[0]
		if i >= order.size():
			continue
		var m = order[i]
		var x: float = L[1]
		var h: float = L[2]
		# cada degrau sobe um depois do outro (3º, 2º, 1º)
		var delay: float = [0.9, 0.55, 0.2][i]
		var k := clampf((t - delay) * 2.5, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3.0)
		var bh := h * k
		var col: Color = [GOLD, Color(0.8, 0.84, 0.9), Color(0.85, 0.55, 0.3)][i]
		var blk := Rect2(x, base_y - bh, 160, bh)
		g.draw_polygon(PackedVector2Array([blk.position, Vector2(blk.end.x, blk.position.y), blk.end, Vector2(blk.position.x, blk.end.y)]),
			PackedColorArray([Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, a), Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, a), Color(0.03, 0.06, 0.07, a), Color(0.03, 0.06, 0.07, a)]))
		g.draw_rect(blk, Color(col, a), false, 2.0)
		if k <= 0.05:
			continue
		# colocação de verdade (empate em tudo divide a posição, igual ao placar)
		var pos: int = g.ffa_rank(m)
		UI.title(g, "%dº" % pos, Vector2(x, base_y - bh + 40), 30, Color(col, k * a), HORIZONTAL_ALIGNMENT_CENTER, 160.0)
		# retrato e nome em cima do degrau
		var ps := 86.0 if i == 0 else 72.0
		var pr := Rect2(x + 80 - ps * 0.5, base_y - bh - ps - 34, ps, ps)
		UI.portrait(g, m.cls, pr, false, k * a)
		if pos == 1:
			UIC.crown_mark(g, Vector2(x + 80, pr.position.y - 10))
		var isme: bool = m.team == me.team if g.ffa_duplas else m == me
		UI.title(g, g.ffa_nome(m), Vector2(x, base_y - bh - 14), 12 if g.ffa_duplas else 16, Color(GOLD if isme else CREAM, k * a), HORIZONTAL_ALIGNMENT_CENTER, 160.0)
		UI.text(g, "%d pts  ·  %d abates" % [g.ffa_pts(m), int(g.ffa_team_score(m.team)[2]) if g.ffa_duplas else m.kills], Vector2(x, base_y - bh - 1), 11, Color(0.75, 0.88, 0.88, k * a), HORIZONTAL_ALIGNMENT_CENTER, 160.0)
		# build do lutador embaixo do degrau
		var n: int = m.cards.size()
		var w := n * 24.0 - 4.0
		for j in range(n):
			var cd: Dictionary = g.card_by_id(m.cards[j])
			var c := Vector2(x + 80 - w * 0.5 + 10 + j * 24.0, base_y + 18)
			var rc := UIC.rar_col(str(cd.get("raridade", "comum")))
			var fc := UIC.fam_col(g, str(cd.get("familia", "")))
			var sh := UIC.chamfer(Rect2(c - Vector2(10, 10), Vector2(20, 20)), 4.0)
			g.draw_colored_polygon(sh, Color(fc.r * 0.18, fc.g * 0.18, fc.b * 0.18, k * a))
			UIC.outline(g, sh, Color(rc, k * a), 1.0)
			UIC.icon_carta(g, cd, c, 6.0, Color(fc.lightened(0.3), k * a))
	g.draw_line(Vector2(180, base_y), Vector2(780, base_y), Color(TEAL, 0.5 * a), 1.0)
	# destaques da partida
	var ka := clampf((t - 1.3) * 3.0, 0.0, 1.0) * a
	if ka > 0.0:
		var mk = order[0]
		var md = order[0]
		for m in g.P:
			if m.kills > mk.kills:
				mk = m
			if m.dmg_done > md.dmg_done:
				md = m
		var boxes := [["MAIS ABATES", mk.pname, "%d abates" % mk.kills], ["MAIS DANO", md.pname, "%d de dano" % int(md.dmg_done)],
			["VOCÊ", "%dº lugar" % rk, "%d pts · %d rounds vencidos" % [me.pts, me.rwins]]]
		for i in range(3):
			var r := Rect2(150 + i * 226, 450, 210, 56)
			g.draw_rect(r, Color(0.02, 0.07, 0.085, 0.9 * ka))
			g.draw_rect(r, Color(TEAL, 0.45 * ka), false, 1.0)
			UI.text(g, boxes[i][0], Vector2(r.position.x + 12, r.position.y + 16), 10, Color(TEAL, ka))
			UI.title(g, boxes[i][1], Vector2(r.position.x + 12, r.position.y + 36), 16, Color(CREAM, ka), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20.0, false)
			UI.text(g, boxes[i][2], Vector2(r.position.x + 12, r.position.y + 50), 11, Color(0.75, 0.85, 0.86, ka), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20.0)
	# fora do pódio: a sua build aparece embaixo dos destaques
	if rk > 3 and ka > 0.0 and not me.cards.is_empty():
		var n: int = me.cards.size()
		var w := n * 24.0 - 4.0
		UI.text(g, "SUA BUILD", Vector2(480 - w * 0.5 - 70, 530), 10, Color(TEAL, ka), HORIZONTAL_ALIGNMENT_RIGHT, 62.0)
		for j in range(n):
			var cd: Dictionary = g.card_by_id(me.cards[j])
			var c := Vector2(480 - w * 0.5 + 10 + j * 24.0, 526)
			var rc := UIC.rar_col(str(cd.get("raridade", "comum")))
			var fc := UIC.fam_col(g, str(cd.get("familia", "")))
			var sh := UIC.chamfer(Rect2(c - Vector2(10, 10), Vector2(20, 20)), 4.0)
			g.draw_colored_polygon(sh, Color(fc.r * 0.18, fc.g * 0.18, fc.b * 0.18, ka))
			UIC.outline(g, sh, Color(rc, ka), 1.0)
			UIC.icon_carta(g, cd, c, 6.0, Color(fc.lightened(0.3), ka))
	# combos secretos da sua build (NOVO = descoberto nesta partida, ainda não está no perfil)
	if ka > 0.0:
		var partes: Array = []
		for cb in UIC.CARTAS.combos_ativos(g, me.cards):
			var id := str(cb.get("id", ""))
			var novo: bool = int(g.prof.get("stats", {}).get("combo:" + id, 0)) == 0
			partes.append(str(cb.get("nome", "")).to_upper() + ("  (NOVO!)" if novo else ""))
		if not partes.is_empty():
			UI.text(g, "✦ COMBOS: " + "  ·  ".join(partes), Vector2(0, 552), 12, Color(0.95, 0.65, 1.0, ka), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	if g.msg_t > 0.35:
		UI.text(g, "ESPAÇO continua", Vector2(0, 574), 11, Color(1, 1, 1, (0.55 + 0.25 * sin(g.gtime * 4.0)) * a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
