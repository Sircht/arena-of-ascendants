extends RefCounted
# Escolha de carta do TODOS CONTRA TODOS: no começo de cada round aparecem 3 cartas (4 para o último colocado).
# Clique numa carta (ou 1, 2, 3, 4). R sorteia de novo (poucas vezes por partida). O jogo fica parado enquanto isso.
# Visual no estilo da tela de heróis (Santuário: creme, turquesa, dourado; Oswald nos títulos, Barlow no texto).
# Só desenha: as regras ficam em nucleo/cartas.gd e os números/textos em data/cartas.json.

const UI := preload("res://interface/ui.gd")
const CARTAS := preload("res://nucleo/cartas.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const CREAM := Color(0.98, 0.93, 0.8)
const TEAL := Color(0.3, 0.83, 0.85)
const INK := Color(0.025, 0.05, 0.065)
const GOOD := Color(0.55, 0.95, 0.6)
const BAD := Color(1.0, 0.45, 0.42)
const CW := 196.0          # largura da carta
const CH := 292.0          # altura da carta
const GAP := 20.0
const TOP := 150.0         # y das cartas
const CUT := 12.0          # canto cortado da moldura


# ---------------------------------------------------------------- cores
static func rar_col(r: String) -> Color:
	match r:
		"rara":
			return Color(0.72, 0.5, 1.0)
		"lendaria":
			return Color(1.0, 0.76, 0.25)
		"maldita":
			return Color(0.95, 0.25, 0.35)
	return Color(0.55, 0.82, 0.95)


static func rar_name(r: String) -> String:
	return {"comum": "COMUM", "rara": "RARA", "lendaria": "LENDÁRIA", "maldita": "MALDITA"}.get(r, r.to_upper())


static func rar_gems(r: String) -> int:
	return {"comum": 1, "rara": 2, "lendaria": 3, "maldita": 3}.get(r, 1)


# [r, g, b] do json -> Color
static func arr_col(a, def: Color) -> Color:
	if a is Array and a.size() >= 3:
		return Color(float(a[0]), float(a[1]), float(a[2]))
	return def


static func fam_col(g, fam: String) -> Color:
	return arr_col(g.CARD_FAM.get(fam, {}).get("cor", []), Color(0.7, 0.75, 0.85))


static func fam_name(g, fam: String) -> String:
	return str(g.CARD_FAM.get(fam, {}).get("nome", fam.capitalize()))


static func ca(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)


# ---------------------------------------------------------------- posições
static func card_rect(g, i: int) -> Rect2:
	var n: int = g.card_opts.size()
	var w := n * CW + (n - 1) * GAP
	return Rect2(480.0 - w * 0.5 + i * (CW + GAP), TOP, CW, CH)


static func reroll_rect() -> Rect2:
	return Rect2(350, 446, 260, 40)


static func click(g, mp: Vector2) -> void:
	for i in range(g.card_opts.size()):
		if card_rect(g, i).has_point(mp):
			g.choose_card(i)
			return
	if reroll_rect().has_point(mp):
		g.reroll_cards()


static func key(g, code: int) -> void:
	match code:
		KEY_1, KEY_2, KEY_3, KEY_4:
			g.choose_card(code - KEY_1)
		KEY_R:
			g.reroll_cards()
		KEY_LEFT, KEY_A:
			mover_foco(g, -1)
		KEY_RIGHT, KEY_D:
			mover_foco(g, 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if g.card_focus >= 0:
				g.choose_card(g.card_focus)


# teclado/controle: anda o destaque entre as cartas (com som de hover)
static func mover_foco(g, d: int) -> void:
	var n: int = g.card_opts.size()
	if n == 0 or g.card_pick >= 0:
		return
	g.card_focus = (1 if d > 0 else n - 2) if g.card_focus < 0 else clampi(g.card_focus + d, 0, n - 1)
	g.card_focus = clampi(g.card_focus, 0, n - 1)


# controle: D-pad ou analógico esquerdo escolhem, A pega, Y sorteia de novo. Devolve true se usou o evento.
static func pad(g, ev: InputEvent) -> bool:
	var jb := ev as InputEventJoypadButton
	if jb != null and jb.pressed:
		match jb.button_index:
			JOY_BUTTON_DPAD_LEFT:
				mover_foco(g, -1)
			JOY_BUTTON_DPAD_RIGHT:
				mover_foco(g, 1)
			JOY_BUTTON_A:
				if g.card_focus < 0:
					mover_foco(g, 1)
				else:
					g.choose_card(g.card_focus)
			JOY_BUTTON_Y:
				g.reroll_cards()
			_:
				return false
		return true
	var jm := ev as InputEventJoypadMotion
	if jm != null and jm.axis == JOY_AXIS_LEFT_X:
		if absf(jm.axis_value) < 0.3:
			g.card_stick = 0.0
		elif absf(jm.axis_value) > 0.6 and g.card_stick == 0.0:
			g.card_stick = signf(jm.axis_value)
			mover_foco(g, int(g.card_stick))
		return true
	return false


# polígono com os cantos cortados (moldura das cartas e botões)
static func chamfer(r: Rect2, c: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
		Vector2(r.end.x, r.end.y - c), Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y),
		Vector2(r.position.x, r.end.y - c), Vector2(r.position.x, r.position.y + c)])


static func outline(g, pts: PackedVector2Array, col: Color, w: float) -> void:
	g.draw_polyline(pts + PackedVector2Array([pts[0]]), col, w)


# ---------------------------------------------------------------- ícones (formas simples, sem precisar de arte)
# Para um ícone novo: acrescente um "match" aqui e use o nome no campo "icone" do cartas.json.
static func icon(g, kind: String, c: Vector2, s: float, col: Color) -> void:
	var dark := Color(0, 0, 0, 0.5 * col.a)
	var lite := Color(1, 1, 1, 0.85 * col.a)
	match kind:
		"espada":
			g.draw_line(c + Vector2(-s, s), c + Vector2(s * 0.8, -s * 0.8), col, s * 0.34)
			g.draw_line(c + Vector2(-s * 0.55, s * 0.15), c + Vector2(-s * 0.15, s * 0.55), col, s * 0.26)
			g.draw_circle(c + Vector2(-s, s), s * 0.18, col)
			g.draw_line(c + Vector2(-s * 0.8, s * 0.8), c + Vector2(s * 0.5, -s * 0.5), lite, maxf(1.0, s * 0.08))
		"escudo":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(s * 0.8, -s * 0.8), c + Vector2(s * 0.7, s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.7, s * 0.2)]), col)
			g.draw_line(c + Vector2(0, -s * 0.6), c + Vector2(0, s * 0.7), dark, maxf(1.0, s * 0.12))
			g.draw_line(c + Vector2(-s * 0.55, -s * 0.55), c + Vector2(-s * 0.45, s * 0.05), lite, maxf(1.0, s * 0.1))
			g.draw_circle(c + Vector2(0, -s * 0.05), s * 0.14, lite)
		"bota":
			# bota com asa bem marcada (3 penas grandes)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.35, -s * 0.9), c + Vector2(s * 0.3, -s * 0.9), c + Vector2(s * 0.3, s * 0.2), c + Vector2(s * 0.95, s * 0.45), c + Vector2(s * 0.95, s * 0.8), c + Vector2(-s * 0.35, s * 0.8)]), col)
			g.draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.72), Vector2(s * 1.4, s * 0.24)), col.darkened(0.35))
			g.draw_rect(Rect2(c + Vector2(-s * 0.4, -s * 0.95), Vector2(s * 0.75, s * 0.24)), col.darkened(0.2))
			for k in range(3):
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.35, -s * 0.5 + k * s * 0.3), c + Vector2(-s * (1.35 - k * 0.12), -s * (0.85 - k * 0.18)), c + Vector2(-s * (1.1 - k * 0.12), -s * (0.4 - k * 0.22))]), col.lightened(0.2))
		"relogio":
			# ampulheta: vidro, areia em cima e embaixo, fio no meio
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s), c + Vector2(s * 0.7, -s), c + Vector2(0, -s * 0.12)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, s), c + Vector2(s * 0.7, s), c + Vector2(0, s * 0.12)]), col.darkened(0.25))
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.45, -s * 0.62), c + Vector2(s * 0.45, -s * 0.62), c + Vector2(0, -s * 0.15)]), lite)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.45, s * 0.62), c + Vector2(s * 0.45, s * 0.62), c + Vector2(0, s * 0.15)]), lite)
			g.draw_line(c + Vector2(0, -s * 0.15), c + Vector2(0, s * 0.15), lite, maxf(1.0, s * 0.1))
			g.draw_line(c + Vector2(-s * 0.85, -s), c + Vector2(s * 0.85, -s), col, maxf(1.0, s * 0.14))
			g.draw_line(c + Vector2(-s * 0.85, s), c + Vector2(s * 0.85, s), col, maxf(1.0, s * 0.14))
		"gota":
			g.draw_circle(c + Vector2(0, s * 0.3), s * 0.65, col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.6, s * 0.1), c + Vector2(-s * 0.6, s * 0.1)]), col)
			g.draw_circle(c + Vector2(-s * 0.25, -s * 0.05), s * 0.2, lite)
		"coracao":
			g.draw_circle(c + Vector2(-s * 0.4, -s * 0.2), s * 0.48, col)
			g.draw_circle(c + Vector2(s * 0.4, -s * 0.2), s * 0.48, col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.86, 0), c + Vector2(s * 0.86, 0), c + Vector2(0, s)]), col)
			g.draw_circle(c + Vector2(-s * 0.42, -s * 0.28), s * 0.18, lite)
		"folha":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s * 0.8), c + Vector2(-s * 0.7, -s * 0.2), c + Vector2(0, -s * 0.85), c + Vector2(s * 0.85, -s * 0.9), c + Vector2(s * 0.6, 0), c + Vector2(0, s * 0.6)]), col)
			g.draw_line(c + Vector2(-s * 0.8, s * 0.8), c + Vector2(s * 0.5, -s * 0.55), dark, maxf(1.0, s * 0.1))
			g.draw_line(c + Vector2(-s * 0.55, s * 0.55), c + Vector2(-s * 0.1, s * 0.1), lite, maxf(1.0, s * 0.08))
		"raio":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s), c + Vector2(-s * 0.6, s * 0.15), c + Vector2(0, s * 0.15), c + Vector2(-s * 0.2, s), c + Vector2(s * 0.6, -s * 0.15), c + Vector2(0, -s * 0.15)]), col)
			g.draw_line(c + Vector2(s * 0.05, -s * 0.75), c + Vector2(-s * 0.35, s * 0.05), lite, maxf(1.0, s * 0.1))
		"olho":
			# pálpebra em cima, íris com anel e brilho
			var pts := PackedVector2Array()
			for k in range(20):
				var a := TAU * k / 20.0
				pts.append(c + Vector2(cos(a) * s, sin(a) * s * 0.55))
			g.draw_colored_polygon(pts, col)
			var lid := PackedVector2Array()
			for k in range(5):
				var a2 := deg_to_rad(200.0 + k * 35.0)
				lid.append(c + Vector2(cos(a2) * s * 0.94, sin(a2) * s * 0.52))
			g.draw_polyline(lid, dark, maxf(1.0, s * 0.14))
			g.draw_circle(c, s * 0.4, dark)
			g.draw_arc(c, s * 0.4, 0.0, TAU, 20, col.lightened(0.3), maxf(1.0, s * 0.08))
			g.draw_circle(c, s * 0.18, Color(1, 1, 1, col.a))
			g.draw_circle(c + Vector2(-s * 0.14, -s * 0.14), s * 0.09, lite)
		"caveira":
			# olhos, nariz e dentes
			g.draw_circle(c + Vector2(0, -s * 0.15), s * 0.75, col)
			g.draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.35), Vector2(s * 0.8, s * 0.5)), col)
			g.draw_circle(c + Vector2(-s * 0.3, -s * 0.15), s * 0.2, dark)
			g.draw_circle(c + Vector2(s * 0.3, -s * 0.15), s * 0.2, dark)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, s * 0.08), c + Vector2(-s * 0.12, s * 0.32), c + Vector2(s * 0.12, s * 0.32)]), dark)
			for k in range(3):
				var tx := -s * 0.2 + k * s * 0.2
				g.draw_line(c + Vector2(tx, s * 0.42), c + Vector2(tx, s * 0.78), dark, maxf(1.0, s * 0.08))
			g.draw_circle(c + Vector2(-s * 0.45, -s * 0.45), s * 0.14, lite)
		"espinho":
			for k in range(8):
				var a := TAU * k / 8.0
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a), sin(a)) * s, c + Vector2(cos(a + 0.45), sin(a + 0.45)) * s * 0.45, c + Vector2(cos(a - 0.45), sin(a - 0.45)) * s * 0.45]), col)
			g.draw_circle(c, s * 0.42, col)
			g.draw_circle(c + Vector2(-s * 0.12, -s * 0.12), s * 0.14, lite)
		"seta":
			g.draw_line(c + Vector2(-s, s * 0.6), c + Vector2(s * 0.6, -s * 0.5), col, maxf(1.0, s * 0.22))
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s, -s * 0.85), c + Vector2(s * 0.15, -s * 0.55), c + Vector2(s * 0.8, -s * 0.05)]), col)
			g.draw_line(c + Vector2(-s, s * 0.6), c + Vector2(-s * 0.72, s * 0.95), col, maxf(1.0, s * 0.14))
		"circulo":
			# bolha: círculo translúcido + brilho + bolhinha satélite
			g.draw_circle(c, s * 0.85, ca(col, 0.45))
			g.draw_arc(c, s * 0.85, 0.0, TAU, 32, col, maxf(1.0, s * 0.14))
			g.draw_circle(c + Vector2(-s * 0.3, -s * 0.35), s * 0.26, Color(1, 1, 1, 0.85 * col.a))
			g.draw_circle(c + Vector2(s * 0.72, -s * 0.68), s * 0.3, ca(col, 0.6))
			g.draw_arc(c + Vector2(s * 0.72, -s * 0.68), s * 0.3, 0.0, TAU, 16, col, maxf(1.0, s * 0.1))
		"chama":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.35, -s * 0.35), c + Vector2(s * 0.75, -s * 0.1), c + Vector2(s * 0.7, s * 0.5), c + Vector2(0, s), c + Vector2(-s * 0.7, s * 0.5), c + Vector2(-s * 0.6, -s * 0.1), c + Vector2(-s * 0.25, s * 0.05)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.1), c + Vector2(s * 0.35, s * 0.45), c + Vector2(0, s * 0.8), c + Vector2(-s * 0.35, s * 0.45)]), Color(1, 0.95, 0.7, col.a))
			g.draw_circle(c + Vector2(0, s * 0.45), s * 0.14, Color(1, 1, 1, 0.9 * col.a))
		"punho":
			g.draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.5), Vector2(s * 1.4, s * 0.9)), col)
			for k in range(4):
				g.draw_line(c + Vector2(-s * 0.7 + k * s * 0.35 + s * 0.17, -s * 0.5), c + Vector2(-s * 0.7 + k * s * 0.35 + s * 0.17, -s * 0.15), dark, maxf(1.0, s * 0.08))
			g.draw_rect(Rect2(c + Vector2(-s * 0.5, s * 0.4), Vector2(s * 1.0, s * 0.6)), col.darkened(0.2))
			g.draw_line(c + Vector2(-s * 0.55, -s * 0.42), c + Vector2(s * 0.55, -s * 0.42), lite, maxf(1.0, s * 0.09))
		"lua":
			g.draw_circle(c, s * 0.85, col)
			g.draw_circle(c + Vector2(s * 0.4, -s * 0.25), s * 0.7, Color(0.02, 0.05, 0.07, col.a))
			# crateras na parte visível
			g.draw_circle(c + Vector2(-s * 0.35, -s * 0.3), s * 0.14, col.darkened(0.3))
			g.draw_circle(c + Vector2(-s * 0.2, s * 0.35), s * 0.1, col.darkened(0.3))
		"presa":
			# duas presas curvas, pontas viradas para dentro
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.85), c + Vector2(-s * 0.05, -s * 0.85), c + Vector2(-s * 0.28, s * 0.1), c + Vector2(-s * 0.18, s * 0.95), c + Vector2(-s * 0.42, s * 0.35)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.8, -s * 0.85), c + Vector2(s * 0.05, -s * 0.85), c + Vector2(s * 0.28, s * 0.1), c + Vector2(s * 0.18, s * 0.95), c + Vector2(s * 0.42, s * 0.35)]), col.darkened(0.15))
			g.draw_line(c + Vector2(-s * 0.55, -s * 0.7), c + Vector2(-s * 0.3, s * 0.55), lite, maxf(1.0, s * 0.08))
		"martelo":
			# cabo grosso + cabeça grande com brilho
			g.draw_line(c + Vector2(-s * 0.85, s * 0.95), c + Vector2(s * 0.35, -s * 0.25), col.darkened(0.3), maxf(1.0, s * 0.3))
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.15, -s * 0.95), c + Vector2(s * 0.45, -s * 1.0), c + Vector2(s * 1.0, -s * 0.15), c + Vector2(s * 0.55, s * 0.2), c + Vector2(-s * 0.05, -s * 0.2)]), col)
			g.draw_line(c + Vector2(s * 0.15, -s * 0.8), c + Vector2(s * 0.75, -s * 0.35), lite, maxf(1.0, s * 0.1))
		"coroa":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.6), c + Vector2(-s, -s * 0.5), c + Vector2(-s * 0.5, 0), c + Vector2(0, -s * 0.8), c + Vector2(s * 0.5, 0), c + Vector2(s, -s * 0.5), c + Vector2(s, s * 0.6)]), col)
			g.draw_rect(Rect2(c + Vector2(-s, s * 0.45), Vector2(s * 2.0, s * 0.3)), col.darkened(0.25))
			g.draw_circle(c + Vector2(0, s * 0.2), s * 0.16, Color(1.0, 0.3, 0.35, col.a))
			g.draw_circle(c + Vector2(-s * 0.55, -s * 0.15), s * 0.1, lite)
			g.draw_circle(c + Vector2(s * 0.55, -s * 0.15), s * 0.1, lite)
		"bomba":
			g.draw_circle(c + Vector2(-s * 0.1, s * 0.15), s * 0.75, col)
			g.draw_circle(c + Vector2(-s * 0.35, -s * 0.1), s * 0.18, Color(1, 1, 1, 0.5 * col.a))
			g.draw_line(c + Vector2(s * 0.35, -s * 0.45), c + Vector2(s * 0.7, -s * 0.85), col.darkened(0.3), maxf(1.0, s * 0.12))
			g.draw_circle(c + Vector2(s * 0.75, -s * 0.9), s * 0.18, Color(1.0, 0.7, 0.3, col.a))
			# faísca: 4 risquinhos ao redor do pavio
			for k in range(4):
				var a2 := TAU * k / 4.0 + PI * 0.25
				g.draw_line(c + Vector2(s * 0.75, -s * 0.9) + Vector2(cos(a2), sin(a2)) * s * 0.24, c + Vector2(s * 0.75, -s * 0.9) + Vector2(cos(a2), sin(a2)) * s * 0.42, Color(1.0, 0.85, 0.4, col.a), maxf(1.0, s * 0.08))
		"espiral":
			var prev := c
			for k in range(1, 28):
				var a := k * 0.45
				var p := c + Vector2(cos(a), sin(a)) * s * k / 27.0
				g.draw_line(prev, p, col, maxf(1.0, s * 0.18))
				prev = p
			g.draw_circle(c, s * 0.16, col)
		"livro":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.7), c + Vector2(0, -s * 0.5), c + Vector2(0, s * 0.8), c + Vector2(-s, s * 0.6)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s, -s * 0.7), c + Vector2(0, -s * 0.5), c + Vector2(0, s * 0.8), c + Vector2(s, s * 0.6)]), col.darkened(0.2))
			# linhas de página nas duas páginas
			for k in range(3):
				var ly := -s * 0.3 + k * s * 0.35
				g.draw_line(c + Vector2(-s * 0.8, ly), c + Vector2(-s * 0.15, ly + s * 0.08), dark, maxf(1.0, s * 0.07))
				g.draw_line(c + Vector2(s * 0.15, ly + s * 0.08), c + Vector2(s * 0.8, ly), dark, maxf(1.0, s * 0.07))
			g.draw_circle(c + Vector2(s * 0.5, 0), s * 0.18, Color(1, 1, 1, 0.7 * col.a))
		"calice":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.75, -s * 0.85), c + Vector2(s * 0.75, -s * 0.85), c + Vector2(s * 0.45, -s * 0.05), c + Vector2(-s * 0.45, -s * 0.05)]), col)
			g.draw_line(c + Vector2(0, -s * 0.05), c + Vector2(0, s * 0.7), col, maxf(1.0, s * 0.2))
			g.draw_rect(Rect2(c + Vector2(-s * 0.5, s * 0.65), Vector2(s, s * 0.25)), col)
			g.draw_rect(Rect2(c + Vector2(-s * 0.6, -s * 0.75), Vector2(s * 1.2, s * 0.25)), Color(0.85, 0.15, 0.25, col.a))
			g.draw_line(c + Vector2(-s * 0.5, -s * 0.6), c + Vector2(-s * 0.3, -s * 0.2), lite, maxf(1.0, s * 0.1))
		"pena":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s), c + Vector2(-s * 0.4, s * 0.1), c + Vector2(s * 0.2, -s * 0.6), c + Vector2(s * 0.9, -s), c + Vector2(s * 0.6, -s * 0.2), c + Vector2(0, s * 0.4)]), col)
			g.draw_line(c + Vector2(-s * 0.85, s * 1.05), c + Vector2(s * 0.7, -s * 0.75), dark, maxf(1.0, s * 0.08))
			g.draw_line(c + Vector2(-s * 0.15, s * 0.05), c + Vector2(-s * 0.55, s * 0.5), dark, maxf(1.0, s * 0.07))
			g.draw_line(c + Vector2(s * 0.35, -s * 0.35), c + Vector2(s * 0.05, s * 0.05), dark, maxf(1.0, s * 0.07))
		"sol":
			for k in range(10):
				var a := TAU * k / 10.0
				g.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.6, c + Vector2(cos(a), sin(a)) * s, col, maxf(1.0, s * 0.16))
			g.draw_circle(c, s * 0.5, col)
			g.draw_circle(c + Vector2(-s * 0.12, -s * 0.12), s * 0.16, lite)
		"trevo":
			for k in range(4):
				var a := PI * 0.25 + TAU * k / 4.0
				g.draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.42, s * 0.4, col)
			g.draw_line(c, c + Vector2(s * 0.35, s), col.darkened(0.25), maxf(1.0, s * 0.16))
			g.draw_circle(c + Vector2(-s * 0.3, -s * 0.3), s * 0.12, lite)
		"coringa":
			var cr := Rect2(c - Vector2(s * 0.65, s * 0.9), Vector2(s * 1.3, s * 1.8))
			g.draw_rect(Rect2(cr.position + Vector2(s * 0.25, -s * 0.12), cr.size), col.darkened(0.4))
			g.draw_rect(cr, col)
			g.draw_rect(cr.grow(-s * 0.12), Color(0.02, 0.05, 0.07, col.a), false, maxf(1.0, s * 0.08))
			UI.title(g, "?", Vector2(cr.position.x, c.y + s * 0.42), int(maxf(8.0, s * 1.2)), Color(0.02, 0.05, 0.07, col.a), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, false)
			# estrelinha no canto da carta
			var sp := c + Vector2(s * 0.55, -s * 0.75)
			g.draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -s * 0.22), sp + Vector2(s * 0.06, -s * 0.06), sp + Vector2(s * 0.22, 0), sp + Vector2(s * 0.06, s * 0.06), sp + Vector2(0, s * 0.22), sp + Vector2(-s * 0.06, s * 0.06), sp + Vector2(-s * 0.22, 0), sp + Vector2(-s * 0.06, -s * 0.06)]), Color(1, 1, 1, 0.9 * col.a))
		_:
			# estrela
			var pts := PackedVector2Array()
			for k in range(10):
				var a := -PI * 0.5 + TAU * k / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * (s if k % 2 == 0 else s * 0.42))
			g.draw_colored_polygon(pts, col)
			g.draw_circle(c, s * 0.18, lite)


# coroa em cima do nome de quem lidera (coordenadas de tela)
static func crown_mark(g, c: Vector2) -> void:
	var b := sin(Time.get_ticks_msec() / 260.0) * 1.5
	icon(g, "coroa", c + Vector2(0, b), 9.0, Color(0, 0, 0, 0.6))
	icon(g, "coroa", c + Vector2(0, b - 1.0), 8.0, Color(1.0, 0.82, 0.3))


# ---------------------------------------------------------------- baú de cartas (desenho na arena)
# Regra em nucleo/cartas.gd (bau_passo). Cai do céu, brilha, e o anel enche enquanto alguém abre.
static func draw_bau(g) -> void:
	if g.bau.is_empty():
		return
	var b: Dictionary = g.bau
	var t := Time.get_ticks_msec() / 1000.0
	var cai: float = b["cai"]
	var chao := Vector2(float(b["x"]), float(b["y"]))
	var alt := 260.0 * pow(1.0 - cai, 2.0)   # altura enquanto cai
	var ouro := Color(1.0, 0.8, 0.35)
	# coluna de luz para achar o baú de longe
	var pul := 0.5 + 0.5 * sin(t * 3.0)
	g.draw_colored_polygon(PackedVector2Array([chao + Vector2(-14, 0), chao + Vector2(14, 0), chao + Vector2(6, -220), chao + Vector2(-6, -220)]), Color(1.0, 0.85, 0.45, (0.16 + 0.10 * pul) * cai))
	# anel no chão (do tamanho da área de abrir)
	var raio: float = g.ccfg("bau_raio", 34.0)
	g.draw_set_transform(chao + Vector2(0, 4), 0.0, Vector2(1.0, 0.45))
	g.draw_circle(Vector2.ZERO, raio, Color(1.0, 0.8, 0.35, 0.10 * cai))
	g.draw_arc(Vector2.ZERO, raio, 0.0, TAU, 36, Color(ouro, 0.7 * cai), 2.0)
	var abre: float = clampf(float(b["abre"]) / g.ccfg("bau_segundos_para_abrir", 2.5), 0.0, 1.0)
	if abre > 0.0:
		var quem = b["quem"]
		var col: Color = g.team_col(quem) if quem != null and is_instance_valid(quem) else ouro
		g.draw_arc(Vector2.ZERO, raio + 5.0, -PI * 0.5, -PI * 0.5 + TAU * abre, 40, col, 5.0)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# sombra que cresce enquanto o baú cai
	g.draw_set_transform(chao + Vector2(0, 3), 0.0, Vector2(1.0, 0.4))
	g.draw_circle(Vector2.ZERO, 24.0 * (0.4 + 0.6 * cai), Color(0, 0, 0, 0.35))
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# o baú (pixel art por código): tampa treme quando está quase abrindo
	var tre := sin(t * 40.0) * 1.5 * abre
	var p := chao + Vector2(tre, -alt + sin(t * 2.5) * 1.5 * cai)
	_bau_icone(g, p, 1.6, abre)
	if cai >= 1.0:
		var rot := "ABRINDO..." if abre > 0.0 else "BAÚ DE CARTAS"
		UI.text(g, rot, p + Vector2(-60, -56 - sin(t * 2.5) * 2.0), 13, Color(1.0, 0.88, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 120.0, true)
	# fora da tela: setinha dourada na borda
	var sp: Vector2 = g.transform * p
	if cai >= 1.0 and not g.screen_rect().has_point(sp):
		g.draw_set_transform_matrix(g.transform.affine_inverse())
		var c := Vector2(480, 300)
		var d := sp - c
		var k := minf(absf(450.0 / maxf(absf(d.x), 0.001)), absf(210.0 / maxf(absf(d.y), 0.001)))
		var at := c + d * k
		var ang := d.angle()
		var pts := PackedVector2Array([at + Vector2(16, 0).rotated(ang), at + Vector2(-6, -8).rotated(ang), at + Vector2(-6, 8).rotated(ang)])
		g.draw_colored_polygon(pts, ouro)
		_bau_icone(g, at - Vector2(16, 0).rotated(ang) + Vector2(0, 6), 0.7, 0.0)
		g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# evento Chuva de Meteoros: aviso no chão que enche e a pedra em chamas descendo
static func draw_meteoros(g, chao: bool) -> void:
	var aviso: float = g.ccfg("meteoro_aviso", 1.3)
	var raio: float = g.ccfg("meteoro_raio", 70.0)
	var t := Time.get_ticks_msec() / 1000.0
	for mt in g.meteoros:
		var k := clampf(float(mt["t"]) / aviso, 0.0, 1.0)
		var c := Vector2(float(mt["x"]), float(mt["y"]))
		if chao:
			# aviso: círculo vermelho piscando que enche até a pedra cair, com mira no meio
			var pisca := 0.6 + 0.4 * sin(t * (10.0 + k * 20.0))
			g.draw_set_transform(c, 0.0, Vector2(1.0, 0.55))
			g.draw_circle(Vector2.ZERO, raio, Color(0.9, 0.15, 0.08, 0.16 + 0.12 * pisca))
			g.draw_circle(Vector2.ZERO, raio * k, Color(1.0, 0.4, 0.12, 0.30))
			g.draw_arc(Vector2.ZERO, raio, 0.0, TAU, 40, Color(1.0, 0.45, 0.15, 0.95), 3.0)
			g.draw_arc(Vector2.ZERO, raio * 0.35, 0.0, TAU, 20, Color(1.0, 0.7, 0.3, 0.8), 2.0)
			for an in [0.0, PI * 0.5, PI, PI * 1.5]:
				g.draw_line(Vector2.from_angle(an) * raio * 0.45, Vector2.from_angle(an) * raio * 0.8, Color(1.0, 0.6, 0.25, 0.9), 2.0)
			g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			continue
		# a pedra vem do alto, na diagonal, com rastro de fogo
		var alt := 460.0 * (1.0 - k)
		var p := c + Vector2(alt * 0.45, -alt)
		g.draw_circle(p, 26.0, Color(1.0, 0.5, 0.15, 0.18))
		for j in range(7):
			var q := p + Vector2(j * 8.0, -j * 17.0)
			g.draw_circle(q, 15.0 - j * 1.9, Color(1.0, 0.65 - j * 0.07, 0.2, 0.75 - j * 0.09))
		g.draw_circle(p, 12.0, Color(0.3, 0.2, 0.17))
		g.draw_circle(p + Vector2(-3, -3), 5.0, Color(0.55, 0.38, 0.3))
		g.draw_circle(p + Vector2(4, 3), 3.0, Color(0.2, 0.13, 0.11))
		g.draw_arc(p, 12.0, -0.4, PI * 0.9, 16, Color(1.0, 0.75, 0.35), 3.0)


# baú pequeno: corpo de madeira, faixas e fecho dourados. p = base do baú.
static func _bau_icone(g, p: Vector2, s: float, abre: float) -> void:
	var w := 26.0 * s
	var h := 14.0 * s
	var madeira := Color(0.45, 0.26, 0.14)
	var ouro := Color(1.0, 0.8, 0.35)
	var corpo := Rect2(p.x - w * 0.5, p.y - h, w, h)
	g.draw_rect(corpo.grow(1.5), Color(0.08, 0.05, 0.03))
	g.draw_rect(corpo, madeira)
	g.draw_rect(Rect2(corpo.position.x, corpo.position.y, w, 3.0 * s), madeira.lightened(0.2))
	# tampa (levanta um pouco quando está abrindo; brilho escapa pela fresta)
	var lev := 3.0 * s * abre
	var tampa := Rect2(p.x - w * 0.5, p.y - h - 9.0 * s - lev, w, 9.0 * s)
	if abre > 0.0:
		g.draw_rect(Rect2(tampa.position.x + 2.0, tampa.end.y, w - 4.0, lev + 1.0), Color(1.0, 0.95, 0.6, 0.9))
	g.draw_rect(tampa.grow(1.5), Color(0.08, 0.05, 0.03))
	g.draw_rect(tampa, madeira.lightened(0.1))
	g.draw_rect(Rect2(tampa.position.x, tampa.position.y, w, 2.0 * s), madeira.lightened(0.35))
	for fx in [0.18, 0.82]:
		g.draw_rect(Rect2(p.x - w * 0.5 + w * fx - 1.5 * s, tampa.position.y, 3.0 * s, h + 9.0 * s + lev), ouro)
	g.draw_rect(Rect2(p.x - 3.0 * s, p.y - h - 3.0 * s, 6.0 * s, 6.0 * s), ouro)
	g.draw_rect(Rect2(p.x - 1.0 * s, p.y - h - 1.0 * s, 2.0 * s, 2.0 * s), Color(0.2, 0.1, 0.05))


# ---------------------------------------------------------------- tela de escolha
static var _ultimo_mouse := Vector2.ZERO


static func draw(g) -> void:
	g.draw_set_transform_matrix(g.transform.affine_inverse())
	var t: float = g.card_t
	var a := clampf(t * 4.0, 0.0, 1.0)
	var me = g.P[0]
	var mp: Vector2 = g.get_global_mouse_position()
	# fundo: escurece a arena e cobre o placar do topo
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.01, 0.035, 0.045, 0.84 * a))
	# faixa de cima quase opaca: esconde o placar do topo atrás do título
	g.draw_rect(Rect2(-400, -300, 1760, 370), Color(0.01, 0.035, 0.045, 0.9 * a))
	g.draw_polygon(PackedVector2Array([Vector2(-400, 70), Vector2(1360, 70), Vector2(1360, 150), Vector2(-400, 150)]),
		PackedColorArray([Color(0.01, 0.035, 0.045, 0.9 * a), Color(0.01, 0.035, 0.045, 0.9 * a), Color(0.01, 0.035, 0.045, 0.0), Color(0.01, 0.035, 0.045, 0.0)]))
	for k in range(6):
		g.draw_circle(Vector2(480, 300), 420.0 - k * 60.0, Color(TEAL.r, TEAL.g, TEAL.b, 0.012 * a))
	UI.embers(g, Time.get_ticks_msec() / 1000.0, 30)
	_header(g, a)
	_rivais(g, a)
	var hov_i := -1
	for i in range(g.card_opts.size()):
		if card_rect(g, i).has_point(mp) and g.card_pick < 0:
			hov_i = i
	# o mouse só manda no destaque quando se mexe; parado, vale o do teclado/controle
	var mexeu := mp.distance_to(_ultimo_mouse) > 2.0
	_ultimo_mouse = mp
	if hov_i >= 0 and (mexeu or g.card_focus < 0):
		g.card_focus = hov_i
	if g.card_focus >= 0 and g.card_focus < g.card_opts.size() and g.card_pick < 0:
		hov_i = g.card_focus
	if hov_i >= 0:
		UI.hov(g, card_rect(g, hov_i), true)   # som de hover
	for i in range(g.card_opts.size()):
		if i != hov_i:
			_card(g, i, false)
	if hov_i >= 0:
		_card(g, hov_i, true)
	_reroll(g, mp)
	var hov_fam := str(g.card_opts[hov_i].get("familia", "")) if hov_i >= 0 else ""
	_build(g, me, Rect2(40, 498, 470, 92))
	# coleção: quantos combos secretos você já descobriu (fica no perfil)
	var cd: Array = CARTAS.combos_descobertos(g)
	if int(cd[1]) > 0:
		UI.text(g, "✦ COMBOS DESCOBERTOS  %d/%d" % [cd[0], cd[1]], Vector2(740, 112), 11, Color(0.95, 0.65, 1.0, a), HORIZONTAL_ALIGNMENT_RIGHT, 200.0, true)
	UI.text(g, "1-4 ou clique: pegar   ·   ←/→ e ENTER: escolher com o teclado   ·   R: sortear de novo   ·   controle: D-pad, A pega, Y sorteia", Vector2(0, 598), 10, Color(0.55, 0.7, 0.72, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	_sets(g, me, Rect2(526, 498, 394, 92), hov_fam)
	_fly(g, me)


static func _header(g, a: float) -> void:
	var total := int(g.ccfg("rodadas", 6))
	UI.title(g, "ROUND %d" % g.rodada, Vector2(0, 52), 38, ca(CREAM, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	UI.text(g, "DE %d" % total, Vector2(560, 52), 14, ca(TEAL, a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var sub := "ESCOLHA UMA CARTA"
	if g.card_opts.size() > 3:
		sub = "VOCÊ ESTÁ EM ÚLTIMO  ·  ESCOLHA ENTRE %d CARTAS" % g.card_opts.size()
	UI.text(g, sub, Vector2(0, 72), 13, ca(Color(0.7, 0.88, 0.88), a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	# tempo para escolher
	var tot: float = maxf(1.0, g.ccfg("segundos_para_escolher", 15.0))
	var left := maxf(0.0, tot - g.card_t)
	var k := left / tot
	var bar := Rect2(330, 82, 300, 4)
	g.draw_rect(bar, Color(1, 1, 1, 0.1 * a))
	var bc := GOLD if left > 5.0 else BAD.lerp(GOLD, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
	g.draw_rect(Rect2(bar.position + Vector2(bar.size.x * (1.0 - k) * 0.5, 0), Vector2(bar.size.x * k, bar.size.y)), ca(bc, a))
	UI.text(g, "%d" % ceili(left), Vector2(636, 88), 12, ca(bc, a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	# aviso do sorteio automático: se o tempo acabar sem escolha, o jogo sorteia uma carta
	if g.card_pick < 0:
		if left <= 5.0:
			var pl := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0)
			UI.text(g, "ACABA E SORTEIA SOZINHO!", Vector2(668, 88), 11, ca(BAD.lerp(Color(1, 0.75, 0.6), pl), a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		else:
			UI.text(g, "sem escolher, o jogo sorteia", Vector2(668, 88), 10, ca(Color(0.55, 0.65, 0.68), a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	# evento do round
	var ev: Dictionary = g.evento
	if not ev.is_empty():
		var col := arr_col(ev.get("cor", []), GOLD)
		var r := Rect2(250, 98, 460, 42)
		var sl := 14.0
		var shape := PackedVector2Array([r.position + Vector2(sl, 0), Vector2(r.end.x, r.position.y), Vector2(r.end.x - sl, r.end.y), Vector2(r.position.x, r.end.y)])
		g.draw_colored_polygon(shape, Color(col.r * 0.18, col.g * 0.18, col.b * 0.18, 0.95 * a))
		outline(g, shape, ca(col, 0.8 * a), 1.5)
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
		g.draw_circle(r.position + Vector2(36, 21), 15.0, Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, a))
		g.draw_arc(r.position + Vector2(36, 21), 15.0 + pulse * 2.0, 0.0, TAU, 28, ca(col, (0.4 + 0.4 * pulse) * a), 1.5)
		icon(g, str(ev.get("icone", "estrela")), r.position + Vector2(36, 21), 9.0, ca(col.lightened(0.3), a))
		UI.text(g, "EVENTO DO ROUND", Vector2(r.position.x + 60, r.position.y + 15), 10, ca(col, a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		UI.title(g, str(ev.get("nome", "")).to_upper(), Vector2(r.position.x + 150, r.position.y + 16), 15, ca(CREAM, a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
		UI.text(g, str(ev.get("desc", "")), Vector2(r.position.x + 60, r.position.y + 33), 12, ca(Color(0.85, 0.9, 0.9), a), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80.0)
	elif g.crown != null:
		var who: String = "VOCÊ USA A COROA: TODOS QUEREM SUA CABEÇA" if g.crown == g.P[0] else "%s USA A COROA  ·  DERRUBE PARA +%d PONTOS" % [g.crown.pname.to_upper(), int(g.ccfg("pontos_por_derrubar_coroa", 2))]
		icon(g, "coroa", Vector2(480, 112), 8.0, ca(GOLD, a))
		UI.text(g, who, Vector2(0, 136), 12, ca(GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	elif g.rodada == 1:
		# legenda só no round 1, no slot do evento/coroa (sem evento nem coroa)
		UI.text(g, "◆ bônus  ·  ✕ vermelho = preço  ·  gemas = raridade  ·  junte a família para ativar o conjunto", Vector2(0, 122), 11, ca(Color(0.7, 0.82, 0.84), a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)


# canto de cima à esquerda: o que os rivais pegaram (lendárias e malditas primeiro, depois quem lidera)
static func _rivais(g, a: float) -> void:
	if g.card_rivais.is_empty():
		return
	var peso := {"maldita": 3, "lendaria": 4, "rara": 2, "comum": 1}
	var lst: Array = g.card_rivais.duplicate()
	lst.sort_custom(func(x, y):
		var px: int = peso.get(str(x["c"].get("raridade", "comum")), 1) * 10 - g.ffa_rank(x["m"])
		var py: int = peso.get(str(y["c"].get("raridade", "comum")), 1) * 10 - g.ffa_rank(y["m"])
		return px > py)
	var x := 16.0
	var y := 16.0
	UI.text(g, "RIVAIS ESCOLHERAM", Vector2(x, y + 9), 11, ca(TEAL, a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	for i in range(mini(4, lst.size())):
		# aparecem um por um
		var k := clampf((g.card_t - 0.3 - i * 0.35) * 4.0, 0.0, 1.0) * a
		if k <= 0.0:
			break
		var m = lst[i]["m"]
		var c: Dictionary = lst[i]["c"]
		var col := rar_col(str(c.get("raridade", "comum")))
		var fcol := fam_col(g, str(c.get("familia", "")))
		var ry := y + 16.0 + i * 24.0
		var row := Rect2(x - 4.0 * (1.0 - k) * 10.0, ry, 236, 21)
		g.draw_rect(row, Color(0.02, 0.07, 0.085, 0.85 * k))
		g.draw_rect(Rect2(row.position, Vector2(3, row.size.y)), ca(col, k))
		UI.portrait(g, m.cls, Rect2(row.position.x + 6, ry + 2, 17, 17), false, k)
		UI.text(g, "%dº %s" % [g.ffa_rank(m), m.pname], Vector2(row.position.x + 28, ry + 15), 11, Color(0.85, 0.9, 0.9, k), HORIZONTAL_ALIGNMENT_LEFT, 78.0)
		icon(g, str(c.get("icone", "estrela")), Vector2(row.position.x + 116, ry + 10.5), 6.0, ca(fcol.lightened(0.3), k))
		UI.text(g, str(c.get("nome", "")), Vector2(row.position.x + 127, ry + 15), 11, ca(col.lightened(0.25), k), HORIZONTAL_ALIGNMENT_LEFT, 106.0)


# uma carta, com entrada virando (verso -> frente), destaque ao passar o mouse e brilho por raridade
static func _card(g, i: int, hover: bool) -> void:
	var c: Dictionary = g.card_opts[i]
	var me = g.P[0]
	var r := card_rect(g, i)
	var ms := Time.get_ticks_msec() / 1000.0
	# entrada: sobe e vira, uma depois da outra
	var p := clampf((g.card_anim - i * 0.1) * 2.6, 0.0, 1.0)
	if p <= 0.0:
		return
	var e := 1.0 - pow(1.0 - p, 3.0)
	r.position.y += (1.0 - e) * 70.0
	var chosen: bool = g.card_pick == i
	var faded: bool = g.card_pick >= 0 and not chosen
	if hover:
		r.position.y -= 10.0
		r = r.grow(5.0)
	if chosen:
		r = r.grow(8.0 * minf(1.0, g.card_anim * 5.0))
	if faded:
		r.position.y += minf(1.0, g.card_anim * 3.0) * 30.0
	var al := 0.25 if faded else 1.0
	var flip := absf(cos(minf(p * 1.25, 1.0) * PI))
	var front := p * 1.25 >= 0.5
	var ctr := r.get_center()
	g.draw_set_transform_matrix(g.transform.affine_inverse() * Transform2D(0.0, Vector2(maxf(0.02, flip), 1.0), 0.0, ctr) * Transform2D(0.0, -ctr))
	if not front:
		_back(g, r)
	else:
		_front(g, c, me, r, i, hover, chosen, al, ms)
	g.draw_set_transform_matrix(g.transform.affine_inverse())


static func _back(g, r: Rect2) -> void:
	var sh := chamfer(r, CUT)
	g.draw_colored_polygon(sh, Color(0.03, 0.12, 0.14))
	outline(g, sh, GOLD, 2.0)
	var inner := chamfer(r.grow(-10.0), CUT * 0.6)
	outline(g, inner, Color(TEAL, 0.5), 1.0)
	var c := r.get_center()
	for k in range(3):
		g.draw_arc(c, 26.0 + k * 16.0, 0.0, TAU, 36, Color(TEAL, 0.35 - k * 0.08), 1.5)
	UI.gem(g, c, 14.0, GOLD)
	UI.gem(g, c, 7.0, Color(0.03, 0.12, 0.14))


static func _front(g, c: Dictionary, me, r: Rect2, i: int, hover: bool, chosen: bool, al: float, ms: float) -> void:
	var rar := str(c.get("raridade", "comum"))
	var col := rar_col(rar)
	var fam := str(c.get("familia", ""))
	var fcol := fam_col(g, fam)
	var sh := chamfer(r, CUT)
	# sombra e aura
	g.draw_colored_polygon(chamfer(Rect2(r.position + Vector2(6, 8), r.size), CUT), Color(0, 0, 0, 0.45 * al))
	if hover or chosen or rar in ["lendaria", "maldita"]:
		var pulse := 0.5 + 0.5 * sin(ms * (5.0 if rar == "maldita" else 3.0))
		for k in range(4):
			outline(g, chamfer(r.grow(2.0 + k * 3.0), CUT + k * 2.0), ca(col, (0.22 - k * 0.05) * (0.6 + 0.4 * pulse) * al), 3.0)
	# moldura: cor da raridade escura, miolo escuro com faixa da família
	g.draw_colored_polygon(sh, Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, al))
	var inner := r.grow(-5.0)
	var ish := chamfer(inner, CUT * 0.7)
	g.draw_polygon(ish, PackedColorArray([Color(0.05, 0.1, 0.12, al), Color(0.05, 0.1, 0.12, al), Color(0.05, 0.1, 0.12, al), Color(0.05, 0.1, 0.12, al),
		Color(0.02, 0.04, 0.05, al), Color(0.02, 0.04, 0.05, al), Color(0.02, 0.04, 0.05, al), Color(0.02, 0.04, 0.05, al)]))
	# janela da arte: brilho da família + ícone grande
	var art := Rect2(inner.position.x + 6, inner.position.y + 22, inner.size.x - 12, 108)
	g.draw_rect(art, Color(fcol.r * 0.12, fcol.g * 0.12, fcol.b * 0.12, al))
	var ac := art.get_center() + Vector2(0, 2)
	for k in range(5):
		g.draw_circle(ac, 52.0 - k * 9.0, Color(fcol.r, fcol.g, fcol.b, (0.05 + k * 0.025) * al))
	if rar == "lendaria":
		# raios girando atrás do ícone
		for k in range(10):
			var an := ms * 0.4 + TAU * k / 10.0
			g.draw_colored_polygon(PackedVector2Array([ac, ac + Vector2(cos(an - 0.09), sin(an - 0.09)) * 70.0, ac + Vector2(cos(an + 0.09), sin(an + 0.09)) * 70.0]), Color(1.0, 0.85, 0.4, 0.07 * al))
	if rar == "maldita":
		# rachaduras na janela
		var cr := Color(col.r, col.g, col.b, (0.35 + 0.25 * sin(ms * 5.0)) * al)
		g.draw_polyline(PackedVector2Array([art.position + Vector2(8, 10), art.position + Vector2(30, 34), art.position + Vector2(24, 58), art.position + Vector2(46, 82)]), cr, 1.5)
		g.draw_polyline(PackedVector2Array([Vector2(art.end.x - 6, art.position.y + 6), Vector2(art.end.x - 28, art.position.y + 30), Vector2(art.end.x - 20, art.position.y + 52)]), cr, 1.5)
	# partículas subindo na janela
	for k in range(7):
		var sd := float(i * 13 + k * 7)
		var px := art.position.x + fposmod(sd * 23.7, art.size.x)
		var py := art.end.y - fposmod(ms * (14.0 + fposmod(sd, 9.0)) + sd * 11.0, art.size.y)
		g.draw_rect(Rect2(px, py, 2, 2), Color(fcol.r, fcol.g, fcol.b, 0.5 * al))
	var bob := sin(ms * 2.2 + i) * (3.0 if hover else 1.5)
	icon(g, str(c.get("icone", "estrela")), ac + Vector2(2, 3 + bob), 30.0, Color(0, 0, 0, 0.5 * al))
	icon(g, str(c.get("icone", "estrela")), ac + Vector2(0, bob), 30.0, Color(fcol.lightened(0.35).r, fcol.lightened(0.35).g, fcol.lightened(0.35).b, al))
	g.draw_rect(art, Color(fcol.r, fcol.g, fcol.b, 0.45 * al), false, 1.0)
	# topo: raridade com gemas (maldita avisa que tem preço)
	var gems := rar_gems(rar)
	for k in range(gems):
		UI.gem(g, Vector2(inner.position.x + 14 + k * 10, inner.position.y + 11), 3.5, ca(col, al))
	var rar_txt := rar_name(rar)
	if rar == "maldita":
		rar_txt += "  ·  TEM PREÇO"
	UI.text(g, rar_txt, Vector2(inner.position.x, inner.position.y + 15), 11, ca(col.lightened(0.2), al), HORIZONTAL_ALIGNMENT_RIGHT, inner.size.x - 10.0, true)
	# carta que você já tem: sobe de nível
	var lv := CARTAS.nivel(me, str(c.get("id", "")))
	if lv > 0:
		var lr := Rect2(art.position.x + 6, art.position.y + 6, 62, 18)
		g.draw_rect(lr, Color(0.1, 0.07, 0.02, 0.92 * al))
		g.draw_rect(lr, ca(GOLD, al), false, 1.0)
		UI.title(g, "NÍVEL " + ["", "", "II", "III", "IV", "V"][mini(lv + 1, 5)], Vector2(lr.position.x, lr.position.y + 14), 12, ca(GOLD, al), HORIZONTAL_ALIGNMENT_CENTER, lr.size.x, false)
	# faixa "fecha conjunto" na base da janela
	var cj: Dictionary = CARTAS.efeito_no_conjunto(g, me, c)
	if not cj["ativa"].is_empty():
		var band := Rect2(art.position.x, art.end.y - 18, art.size.x, 18)
		var pl := 0.65 + 0.35 * sin(ms * 6.0)
		g.draw_rect(band, Color(fcol.r * 0.5, fcol.g * 0.5, fcol.b * 0.5, 0.95 * al))
		g.draw_rect(band, Color(1, 0.9, 0.6, pl * al), false, 1.0)
		UI.text(g, "★ ATIVA CONJUNTO %s (%d)" % [fam_name(g, fam).to_upper(), cj["depois"]], Vector2(band.position.x, band.position.y + 13), 11, ca(CREAM, al), HORIZONTAL_ALIGNMENT_CENTER, band.size.x, true)
	# faixa "combo secreto" no topo da janela (não conta qual: só que esta carta fecha um)
	if not CARTAS.completa_combo(g, me, c).is_empty():
		var cb_r := Rect2(art.position.x, art.position.y, art.size.x, 18)
		var cp := 0.6 + 0.4 * sin(ms * 7.0)
		g.draw_rect(cb_r, Color(0.32, 0.12, 0.42, 0.95 * al))
		g.draw_rect(cb_r, Color(0.95, 0.6, 1.0, cp * al), false, 1.0)
		UI.text(g, "✦ COMPLETA UM COMBO SECRETO ✦", Vector2(cb_r.position.x, cb_r.position.y + 13), 11, ca(Color(1.0, 0.85, 1.0), al), HORIZONTAL_ALIGNMENT_CENTER, cb_r.size.x, true)
		for k in range(4):
			var an := ms * 2.0 + TAU * k / 4.0
			g.draw_rect(Rect2(ac + Vector2(cos(an) * 44.0, sin(an) * 30.0) - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.95, 0.6, 1.0, 0.8 * al))
	# nome e família
	UI.title(g, str(c.get("nome", "")), Vector2(inner.position.x + 4, art.end.y + 25), 19 if str(c.get("nome", "")).length() < 18 else 16, ca(CREAM, al), HORIZONTAL_ALIGNMENT_CENTER, inner.size.x - 8.0)
	var ft := ("%s  %d → %d" % [fam_name(g, fam).to_upper(), cj["antes"], cj["depois"]]) if lv == 0 else "%s  ·  SOBE DE NÍVEL" % fam_name(g, fam).to_upper()
	var fw := UI.body_font().get_string_size(ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 22.0
	var chip := Rect2(r.get_center().x - fw * 0.5, art.end.y + 32, fw, 15)
	g.draw_rect(chip, Color(fcol.r * 0.2, fcol.g * 0.2, fcol.b * 0.2, al))
	g.draw_rect(chip, Color(fcol.r, fcol.g, fcol.b, 0.7 * al), false, 1.0)
	icon(g, str(g.CARD_FAM.get(fam, {}).get("icone", "estrela")), chip.position + Vector2(9, 7.5), 4.5, ca(fcol, al))
	UI.text(g, ft, Vector2(chip.position.x + 16, chip.position.y + 11.5), 11, ca(fcol.lightened(0.25), al))
	# efeitos: número grande colorido + rótulo
	var y := art.end.y + 66.0
	var lines: Array = CARTAS.linhas(g, c.get("efeitos", {}))
	for ln in lines:
		var vc: Color = GOOD if ln["bom"] else BAD
		if not bool(ln["bom"]):
			# preço destacado: faixa vermelha atrás da linha inteira (2 linhas se o rótulo quebrar)
			var bh := 18.0
			if str(ln["v"]) != "":
				var bf0 := UI.body_font()
				if bf0.get_string_size(ln["r"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > inner.size.x - 66.0:
					bh = 31.0
			g.draw_rect(Rect2(inner.position.x + 4, y - 13, inner.size.x - 8, bh), Color(BAD.r, BAD.g, BAD.b, 0.18 * al))
		if ln["v"] == "":
			UI.text(g, "✕" if not ln["bom"] else "◆", Vector2(inner.position.x + 10, y), 12, ca(GOLD if ln["bom"] else BAD, al))
			UI.text(g, ln["r"], Vector2(inner.position.x + 24, y), 13, ca(CREAM, al), HORIZONTAL_ALIGNMENT_LEFT, inner.size.x - 30.0)
		else:
			UI.title(g, ln["v"], Vector2(inner.position.x + 6, y + 1), 15, ca(vc, al), HORIZONTAL_ALIGNMENT_RIGHT, 50.0, false)
			# rótulo comprido quebra em duas linhas
			var lw := inner.size.x - 66.0
			var bf := UI.body_font()
			if bf.get_string_size(ln["r"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= lw:
				UI.text(g, ln["r"], Vector2(inner.position.x + 62, y), 13, ca(CREAM, al), HORIZONTAL_ALIGNMENT_LEFT, lw)
			elif bf.get_string_size(ln["r"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= lw:
				UI.text(g, ln["r"], Vector2(inner.position.x + 62, y), 12, ca(CREAM, al), HORIZONTAL_ALIGNMENT_LEFT, lw)
			else:
				g.draw_multiline_string(UI.body_font(), Vector2(inner.position.x + 62, y - 1), ln["r"], HORIZONTAL_ALIGNMENT_LEFT, lw, 12, 2, ca(CREAM, al))
				y += 13.0
		y += 19.0
	# lore no pé da carta
	var lore := str(c.get("lore", ""))
	if lore != "":
		g.draw_line(Vector2(inner.position.x + 30, inner.end.y - 36), Vector2(inner.end.x - 30, inner.end.y - 36), Color(col.r, col.g, col.b, 0.3 * al), 1.0)
		g.draw_multiline_string(UI.body_font(), Vector2(inner.position.x + 10, inner.end.y - 22), lore, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x - 20.0, 11, 2, Color(0.62, 0.72, 0.74, al))
	# borda (mais grossa no hover) e brilho correndo nas lendárias
	outline(g, sh, ca(col, al), 3.0 if hover or chosen else 2.0)
	outline(g, ish, Color(col.r, col.g, col.b, 0.35 * al), 1.0)
	# sinergia: você já tem carta dessa família — borda dourada externa
	if int(CARTAS.contar_familias(g, me.cards).get(fam, 0)) > 0:
		outline(g, chamfer(r.grow(3.0), CUT + 3.0), Color(GOLD.r, GOLD.g, GOLD.b, GOLD.a * al), 2.0)
	if rar in ["lendaria", "rara"]:
		var sp := fposmod(ms / (1.0 if rar == "lendaria" else 1.8), 2.2) - 0.6
		var sx := r.position.x + sp * r.size.x
		var gl := Color(1, 0.96, 0.8, (0.1 if rar == "lendaria" else 0.05) * al)
		var x0 := clampf(sx, r.position.x, r.end.x)
		var x1 := clampf(sx + 24.0, r.position.x, r.end.x)
		if x1 > x0:
			g.draw_colored_polygon(PackedVector2Array([Vector2(x0, r.position.y + 2), Vector2(x1, r.position.y + 2), Vector2(maxf(r.position.x, x1 - 40.0), r.end.y - 2), Vector2(maxf(r.position.x, x0 - 40.0), r.end.y - 2)]), gl)
	# tecla
	var kr := Rect2(r.get_center().x - 11, r.end.y - 7, 22, 16)
	g.draw_rect(kr, Color(0.02, 0.05, 0.06, al))
	g.draw_rect(kr, ca(col, al), false, 1.0)
	UI.text(g, str(i + 1), Vector2(kr.position.x, kr.position.y + 12.5), 12, ca(CREAM, al), HORIZONTAL_ALIGNMENT_CENTER, kr.size.x)
	if chosen:
		var fl := maxf(0.0, 1.0 - g.card_anim * 3.0)
		g.draw_colored_polygon(sh, Color(1, 1, 1, 0.6 * fl))


static func _reroll(g, mp: Vector2) -> void:
	if g.card_pick >= 0:
		return
	var rr := reroll_rect()
	var ok: bool = g.card_rolls > 0
	var hv: bool = rr.has_point(mp) and ok
	UI.hov(g, rr, hv)   # som de hover
	var sl := 10.0
	var shape := PackedVector2Array([rr.position + Vector2(sl, 0), Vector2(rr.end.x, rr.position.y), Vector2(rr.end.x - sl, rr.end.y), Vector2(rr.position.x, rr.end.y)])
	g.draw_colored_polygon(shape, GOLD if hv else (Color(0.2, 0.15, 0.05, 0.95) if ok else Color(0.05, 0.08, 0.09, 0.9)))
	outline(g, shape, GOLD if ok else Color(0.3, 0.38, 0.4), 1.5)
	var tc := INK if hv else (CREAM if ok else Color(0.45, 0.52, 0.55))
	# bolinhas: ● uso restante, ○ uso gasto (total vem do config rolar_de_novo)
	var total_rolls := int(g.ccfg("rolar_de_novo", 2))
	var dots := ""
	for k in range(total_rolls):
		if k < g.card_rolls:
			dots += "●"
		else:
			dots += "○"
	UI.title(g, "TROCAR AS %d CARTAS" % g.card_opts.size(), Vector2(rr.position.x + 18, rr.position.y + 26), 15, tc, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	UI.text(g, "R  ·  %s" % dots, Vector2(rr.position.x, rr.position.y + 25), 12, tc, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 18.0)


# mini-carta voando da carta escolhida até o chip dela no painel da build (só durante a animação de escolha)
static func _fly(g, me) -> void:
	if g.card_pick < 0 or g.card_pick >= g.card_opts.size():
		return
	var p := clampf(g.card_anim / 0.7, 0.0, 1.0)
	if p >= 1.0:
		return
	var e := 1.0 - pow(1.0 - p, 3.0)
	var c: Dictionary = g.card_opts[g.card_pick]
	var col := rar_col(str(c.get("raridade", "comum")))
	var de := card_rect(g, g.card_pick).get_center()
	var box := Rect2(40, 498, 470, 92)
	# destino: o chip da carta na build (repetidas aparecem uma vez só, como em _build)
	var unicas: Array = []
	for id in me.cards:
		if not unicas.has(id):
			unicas.append(id)
	var idx := unicas.find(str(c.get("id", "")))
	if idx < 0:
		idx = maxi(0, unicas.size() - 1)
	var ate := build_chip_rect(box, unicas.size(), idx).get_center()
	var pos := de.lerp(ate, e)
	var sz := Vector2(64, 96)
	var r := Rect2(pos - sz * 0.5, sz)
	g.draw_rect(r, Color(0.03, 0.09, 0.11, 0.9))
	outline(g, chamfer(r, 6.0), Color(col.r, col.g, col.b, 0.9), 2.0)
	icon(g, str(c.get("icone", "estrela")), pos, 20.0, Color(col.r, col.g, col.b, 0.9))


# rect do chip da carta i no painel da build (3 fileiras de 4 quando > 8 cartas únicas)
static func build_chip_rect(box: Rect2, n: int, i: int) -> Rect2:
	var tres := n > 8
	var ch := 20.0 if tres else 25.0
	var y0 := 26.0 if tres else 28.0
	var passo := 22.0 if tres else 30.0
	return Rect2(box.position.x + 10 + (i % 4) * 114, box.position.y + y0 + int(i / 4) * passo, 108, ch)


# painel "SUA BUILD": as cartas que você já tem
static func _build(g, me, box: Rect2) -> void:
	g.draw_rect(box, Color(0.02, 0.07, 0.085, 0.88))
	g.draw_rect(box, Color(TEAL, 0.4), false, 1.0)
	UI.title(g, "SUA BUILD", Vector2(box.position.x + 12, box.position.y + 18), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	UI.text(g, "%d carta%s" % [me.cards.size(), "" if me.cards.size() == 1 else "s"], Vector2(box.position.x + 92, box.position.y + 17), 11, Color(0.6, 0.78, 0.8))
	if me.cards.is_empty():
		UI.text(g, "Sua primeira carta começa a build. Juntar cartas da mesma família ativa bônus de conjunto.", Vector2(box.position.x + 12, box.position.y + 46), 12, Color(0.7, 0.82, 0.84), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 24.0)
		return
	# totais somados da build no cabeçalho (só bônus com número, até 4, encurtado para caber)
	var mods: Dictionary = me.mods if me.get("mods") is Dictionary else {}
	var tot_parts: Array = []
	for ln in CARTAS.linhas(g, mods):
		if bool(ln["bom"]) and str(ln["v"]) != "":
			tot_parts.append((str(ln["v"]) + " " + str(ln["r"])).strip_edges())
		if tot_parts.size() >= 4:
			break
	# combos secretos ligados: nome em roxo no canto direito do cabeçalho
	var cbs: Array = CARTAS.combos_ativos(g, me.cards).map(func(cb): return str(cb.get("nome", "")).to_upper())
	var cb_w := 0.0
	if not cbs.is_empty():
		var cb_txt := "✦ " + "  ✦ ".join(cbs)
		cb_w = minf(box.size.x * 0.45, UI.body_font().get_string_size(cb_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0)
		UI.text(g, cb_txt, Vector2(box.end.x - 10 - cb_w, box.position.y + 17), 11, Color(0.95, 0.65, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, cb_w, true)
	if not tot_parts.is_empty():
		var maxw := box.size.x - 170.0 - cb_w
		var tot_txt := "TOTAIS: " + "  ·  ".join(tot_parts)
		while tot_parts.size() > 1 and UI.body_font().get_string_size(tot_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > maxw:
			tot_parts.remove_at(tot_parts.size() - 1)
			tot_txt = "TOTAIS: " + "  ·  ".join(tot_parts) + " …"
		UI.text(g, tot_txt, Vector2(box.position.x + 158, box.position.y + 17), 11, Color(1.0, 0.88, 0.55), HORIZONTAL_ALIGNMENT_LEFT, maxw)
	# cartas repetidas aparecem uma vez só, com o nível (x2, x3)
	var unicas: Array = []
	for id in me.cards:
		if not unicas.has(id):
			unicas.append(id)
	for i in range(unicas.size()):
		var cd: Dictionary = g.card_by_id(unicas[i])
		var lv := CARTAS.nivel(me, str(unicas[i]))
		var col := rar_col(str(cd.get("raridade", "comum")))
		var fcol := fam_col(g, str(cd.get("familia", "")))
		var cr := build_chip_rect(box, unicas.size(), i)
		var shp := chamfer(cr, 5.0)
		g.draw_colored_polygon(shp, Color(fcol.r * 0.16, fcol.g * 0.16, fcol.b * 0.16, 0.95))
		outline(g, shp, Color(col, 0.8), 1.0)
		if lv > 1:
			UI.title(g, "x%d" % lv, Vector2(cr.end.x - 22, cr.position.y + cr.size.y * 0.5 + 4.5), 12, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 18.0, false)
		icon(g, str(cd.get("icone", "estrela")), cr.position + Vector2(13, cr.size.y * 0.5), 7.0, fcol.lightened(0.3))
		UI.text(g, str(cd.get("nome", "")), Vector2(cr.position.x + 25, cr.position.y + cr.size.y * 0.5 + 4.0), 11, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 80.0 if lv <= 1 else 60.0)


# painel "CONJUNTOS": famílias que você tem, degraus e o que a carta sob o mouse muda
static func _sets(g, me, box: Rect2, hov_fam: String) -> void:
	g.draw_rect(box, Color(0.02, 0.07, 0.085, 0.88))
	g.draw_rect(box, Color(TEAL, 0.4), false, 1.0)
	UI.title(g, "CONJUNTOS", Vector2(box.position.x + 12, box.position.y + 18), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	var cont: Dictionary = CARTAS.contar_familias(g, me.cards)
	var fams: Array = cont.keys()
	fams.sort_custom(func(a, b): return cont[a] > cont[b])
	if hov_fam != "" and not fams.has(hov_fam):
		fams.push_front(hov_fam)
	elif hov_fam != "":
		fams.erase(hov_fam)
		fams.push_front(hov_fam)
	if fams.is_empty():
		UI.text(g, "Nenhum ainda. Passe o mouse numa carta para ver a família dela.", Vector2(box.position.x + 12, box.position.y + 46), 12, Color(0.7, 0.82, 0.84), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 24.0)
		return
	var y := box.position.y + 30.0
	for fam in fams.slice(0, 3):
		var n := int(cont.get(fam, 0))
		var prev: bool = fam == hov_fam
		var fcol := fam_col(g, fam)
		var row := Rect2(box.position.x + 8, y, box.size.x - 16, 19)
		if prev:
			g.draw_rect(row, Color(fcol.r * 0.2, fcol.g * 0.2, fcol.b * 0.2, 0.9))
			g.draw_rect(row, Color(fcol, 0.6), false, 1.0)
		icon(g, str(g.CARD_FAM.get(fam, {}).get("icone", "estrela")), row.position + Vector2(11, 9.5), 6.0, fcol)
		UI.text(g, fam_name(g, fam).to_upper(), Vector2(row.position.x + 22, row.position.y + 14), 12, fcol.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, 70.0)
		# pips até o maior degrau
		var ds: Array = CARTAS.degraus(g, fam)
		var top := 4
		if not ds.is_empty():
			top = ds[ds.size() - 1][0]
		for k in range(top):
			var pc := Vector2(row.position.x + 100 + k * 11, row.position.y + 9.5)
			var lit := k < n
			var nxt := prev and k == n
			UI.gem(g, pc, 4.0, fcol if lit else (Color(1, 0.9, 0.6, 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)) if nxt else Color(0.15, 0.22, 0.24)))
		# texto do próximo degrau (ou do último ativo)
		var txt := ""
		var tc := Color(0.65, 0.75, 0.78)
		var alvo := n + (1 if prev else 0)
		for d in ds:
			if d[0] > n or (prev and d[0] == alvo):
				var parts: Array = CARTAS.linhas(g, d[1]).map(func(l): return (l["v"] + " " + l["r"]).strip_edges())
				txt = ("%d: " % d[0]) + ", ".join(parts)
				if prev and d[0] == alvo:
					tc = Color(1, 0.88, 0.55)
					txt = "ATIVA! " + txt
				break
			if d[0] <= n:
				txt = "✓ %d: " % d[0] + ", ".join(CARTAS.linhas(g, d[1]).map(func(l): return (l["v"] + " " + l["r"]).strip_edges()))
				tc = GOOD
		UI.text(g, txt, Vector2(row.position.x + 100 + top * 11 + 6, row.position.y + 14), 11, tc, HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 110.0 - top * 11.0)
		y += 20.0
