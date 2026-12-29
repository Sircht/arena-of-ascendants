extends RefCounted
# Escolha de carta do MODO CAOS: no começo de cada round aparecem 3 cartas (4 para o último colocado).
# Clique numa carta (ou 1, 2, 3, 4). R sorteia de novo, 2 vezes por round (data/cartas.json). O jogo fica parado enquanto isso.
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


# ---------------------------------------------------------------- texto que nunca passa da borda
# Com a janela ampliada a letra sai até uns 2% mais larga do que a medida, e o Godot corta a última.
# Por isso a conta usa 97% da largura.
const FOLGA_LETRA := 0.97
const PE_EFEITOS := 13.0   # folga entre a última linha de efeito e a borda de baixo (onde fica a tecla)


# maior tamanho de letra, de "tam" até "minimo", em que a frase (já traduzida) cabe na largura
static func tam_que_cabe(s: String, tam: int, larg: float, minimo: int = 8, fonte: Font = null) -> int:
	var f := fonte if fonte != null else UI.body_font()
	while tam > minimo and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg * FOLGA_LETRA:
		tam -= 1
	return tam


# separa a frase nas linhas que cabem na largura, sem cortar palavra
static func quebrar(s: String, tam: int, larg: float) -> Array:
	var f := UI.body_font()
	var out: Array = [""]
	for p in s.split(" ", false):
		var junto: String = (str(out[-1]) + " " + p).strip_edges()
		if out[-1] == "" or f.get_string_size(junto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= larg * FOLGA_LETRA:
			out[-1] = junto
		else:
			out.append(p)
	return out


# escreve em uma linha: diminui a letra (até 9) e, se ainda não couber, termina em "..."
static func texto_cabe(g, s: String, pos: Vector2, tam: int, col: Color, larg: float) -> void:
	s = UI.IDIOMA.t(s)
	var f := UI.body_font()
	tam = tam_que_cabe(s, tam, larg, 9)
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg * FOLGA_LETRA:
		while s.length() > 1 and f.get_string_size(s + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg * FOLGA_LETRA:
			s = s.left(-1).strip_edges()
		s += "..."
	g.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)


# onde cai cada linha de efeito da carta. Mede quantas linhas cada frase ocupa de verdade e, se a soma
# passar de "alt", diminui a letra até caber. y e "fim" contam da primeira linha de base.
static func layout_efeitos(lines: Array, larg_carta: float, alt: float) -> Dictionary:
	var f := UI.body_font()
	var itens: Array = []
	var fim := 0.0
	for base in [13, 12, 11, 10, 9]:
		itens = []
		fim = 0.0
		var y := 0.0
		for ln in lines:
			var x := 24.0 if ln["v"] == "" else 62.0
			var larg := larg_carta - x - 4.0
			var txt := UI.IDIOMA.t(str(ln["r"]))
			# uma linha só, se der; senão quebra com a letra um ponto menor
			var tam := tam_que_cabe(txt, base, larg, maxi(9, base - 1))
			var partes := quebrar(txt, tam, larg)
			itens.append({"ln": ln, "linhas": partes, "x": x, "larg": larg, "tam": tam, "y": y})
			fim = y + (partes.size() - 1) * f.get_height(tam)
			y = fim + 19.0 - (13 - base)
		if fim <= alt:
			break
	return {"itens": itens, "fim": fim}


# ---------------------------------------------------------------- posições
static func card_rect(g, i: int) -> Rect2:
	var n: int = g.card_opts.size()
	var w := n * CW + (n - 1) * GAP
	return Rect2(480.0 - w * 0.5 + i * (CW + GAP), TOP, CW, CH)


static func reroll_rect() -> Rect2:
	return Rect2(340, 454, 280, 32)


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
	match kind:
		"coracao_partido":
			UI.STATUS.desenhar_icone(g, kind, c, s, col)   # o mesmo desenho do status FERIDO
		"espada":
			g.draw_line(c + Vector2(-s, s), c + Vector2(s * 0.8, -s * 0.8), col, s * 0.28)
			g.draw_line(c + Vector2(-s * 0.55, s * 0.15), c + Vector2(-s * 0.15, s * 0.55), col, s * 0.22)
			g.draw_circle(c + Vector2(-s, s), s * 0.16, col)
		"escudo":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(s * 0.8, -s * 0.8), c + Vector2(s * 0.7, s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.7, s * 0.2)]), col)
			g.draw_line(c + Vector2(0, -s * 0.6), c + Vector2(0, s * 0.7), dark, maxf(1.0, s * 0.12))
		"bota":
			# bota com asinha
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.35, -s * 0.9), c + Vector2(s * 0.3, -s * 0.9), c + Vector2(s * 0.3, s * 0.2), c + Vector2(s * 0.95, s * 0.45), c + Vector2(s * 0.95, s * 0.8), c + Vector2(-s * 0.35, s * 0.8)]), col)
			g.draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.72), Vector2(s * 1.4, s * 0.2)), col.darkened(0.35))
			g.draw_rect(Rect2(c + Vector2(-s * 0.4, -s * 0.95), Vector2(s * 0.75, s * 0.22)), col.darkened(0.2))
			for k in range(3):
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.35, -s * 0.55 + k * s * 0.28), c + Vector2(-s * (1.25 - k * 0.15), -s * (0.85 - k * 0.2)), c + Vector2(-s * (1.05 - k * 0.15), -s * (0.45 - k * 0.25))]), col.lightened(0.15))
		"relogio":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s), c + Vector2(s * 0.7, -s), c + Vector2(0, 0)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, s), c + Vector2(s * 0.7, s), c + Vector2(0, 0)]), col.darkened(0.25))
			g.draw_line(c + Vector2(-s * 0.85, -s), c + Vector2(s * 0.85, -s), col, maxf(1.0, s * 0.12))
			g.draw_line(c + Vector2(-s * 0.85, s), c + Vector2(s * 0.85, s), col, maxf(1.0, s * 0.12))
		"gota":
			g.draw_circle(c + Vector2(0, s * 0.3), s * 0.65, col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.6, s * 0.1), c + Vector2(-s * 0.6, s * 0.1)]), col)
		"coracao":
			g.draw_circle(c + Vector2(-s * 0.4, -s * 0.2), s * 0.48, col)
			g.draw_circle(c + Vector2(s * 0.4, -s * 0.2), s * 0.48, col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.86, 0), c + Vector2(s * 0.86, 0), c + Vector2(0, s)]), col)
		"folha":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s * 0.8), c + Vector2(-s * 0.7, -s * 0.2), c + Vector2(0, -s * 0.85), c + Vector2(s * 0.85, -s * 0.9), c + Vector2(s * 0.6, 0), c + Vector2(0, s * 0.6)]), col)
			g.draw_line(c + Vector2(-s * 0.8, s * 0.8), c + Vector2(s * 0.5, -s * 0.55), dark, maxf(1.0, s * 0.1))
		"raio":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s), c + Vector2(-s * 0.6, s * 0.15), c + Vector2(0, s * 0.15), c + Vector2(-s * 0.2, s), c + Vector2(s * 0.6, -s * 0.15), c + Vector2(0, -s * 0.15)]), col)
		"olho":
			var pts := PackedVector2Array()
			for k in range(20):
				var a := TAU * k / 20.0
				pts.append(c + Vector2(cos(a) * s, sin(a) * s * 0.55))
			g.draw_colored_polygon(pts, col)
			g.draw_circle(c, s * 0.4, dark)
			g.draw_circle(c, s * 0.18, Color(1, 1, 1, col.a))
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
			g.draw_line(c + Vector2(-s, s * 0.6), c + Vector2(s * 0.6, -s * 0.5), col, maxf(1.0, s * 0.16))
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s, -s * 0.8), c + Vector2(s * 0.2, -s * 0.6), c + Vector2(s * 0.75, -s * 0.05)]), col)
			g.draw_line(c + Vector2(-s, s * 0.6), c + Vector2(-s * 0.7, s), col, maxf(1.0, s * 0.12))
		"circulo":
			g.draw_circle(c, s * 0.9, ca(col, 0.5))
			g.draw_circle(c + Vector2(-s * 0.3, -s * 0.3), s * 0.25, Color(1, 1, 1, 0.8 * col.a))
			g.draw_arc(c, s * 0.9, 0.0, TAU, 32, col, maxf(1.0, s * 0.12))
		"chama":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.35, -s * 0.35), c + Vector2(s * 0.75, -s * 0.1), c + Vector2(s * 0.7, s * 0.5), c + Vector2(0, s), c + Vector2(-s * 0.7, s * 0.5), c + Vector2(-s * 0.6, -s * 0.1), c + Vector2(-s * 0.25, s * 0.05)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.1), c + Vector2(s * 0.35, s * 0.45), c + Vector2(0, s * 0.8), c + Vector2(-s * 0.35, s * 0.45)]), Color(1, 0.95, 0.7, col.a))
		"punho":
			g.draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.5), Vector2(s * 1.4, s * 0.9)), col)
			for k in range(4):
				g.draw_line(c + Vector2(-s * 0.7 + k * s * 0.35 + s * 0.17, -s * 0.5), c + Vector2(-s * 0.7 + k * s * 0.35 + s * 0.17, -s * 0.15), dark, maxf(1.0, s * 0.08))
			g.draw_rect(Rect2(c + Vector2(-s * 0.5, s * 0.4), Vector2(s * 1.0, s * 0.6)), col.darkened(0.2))
		"lua":
			g.draw_circle(c, s * 0.85, col)
			g.draw_circle(c + Vector2(s * 0.4, -s * 0.25), s * 0.7, Color(0.02, 0.05, 0.07, col.a))
		"presa":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s * 0.8), c + Vector2(s * 0.1, -s * 0.8), c + Vector2(-s * 0.2, s), c + Vector2(-s * 0.45, s * 0.1)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s * 0.8), c + Vector2(s * 0.85, -s * 0.8), c + Vector2(s * 0.55, s * 0.3), c + Vector2(s * 0.4, s * 0.6)]), col.darkened(0.15))
		"martelo":
			g.draw_line(c + Vector2(-s * 0.8, s), c + Vector2(s * 0.3, -s * 0.2), col.darkened(0.3), maxf(1.0, s * 0.22))
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.1, -s * 0.9), c + Vector2(s * 0.4, -s * 1.0), c + Vector2(s * 1.0, -s * 0.2), c + Vector2(s * 0.5, s * 0.1)]), col)
		"coroa":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.6), c + Vector2(-s, -s * 0.5), c + Vector2(-s * 0.5, 0), c + Vector2(0, -s * 0.8), c + Vector2(s * 0.5, 0), c + Vector2(s, -s * 0.5), c + Vector2(s, s * 0.6)]), col)
			g.draw_rect(Rect2(c + Vector2(-s, s * 0.45), Vector2(s * 2.0, s * 0.3)), col.darkened(0.25))
			g.draw_circle(c + Vector2(0, s * 0.2), s * 0.16, Color(1.0, 0.3, 0.35, col.a))
		"bomba":
			g.draw_circle(c + Vector2(-s * 0.1, s * 0.15), s * 0.75, col)
			g.draw_circle(c + Vector2(-s * 0.35, -s * 0.1), s * 0.18, Color(1, 1, 1, 0.5 * col.a))
			g.draw_line(c + Vector2(s * 0.35, -s * 0.45), c + Vector2(s * 0.7, -s * 0.85), col.darkened(0.3), maxf(1.0, s * 0.12))
			g.draw_circle(c + Vector2(s * 0.75, -s * 0.9), s * 0.18, Color(1.0, 0.7, 0.3, col.a))
		"espiral":
			var prev := c
			for k in range(1, 28):
				var a := k * 0.45
				var p := c + Vector2(cos(a), sin(a)) * s * k / 27.0
				g.draw_line(prev, p, col, maxf(1.0, s * 0.14))
				prev = p
		"livro":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.7), c + Vector2(0, -s * 0.5), c + Vector2(0, s * 0.8), c + Vector2(-s, s * 0.6)]), col)
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(s, -s * 0.7), c + Vector2(0, -s * 0.5), c + Vector2(0, s * 0.8), c + Vector2(s, s * 0.6)]), col.darkened(0.2))
			g.draw_circle(c + Vector2(s * 0.5, 0), s * 0.18, Color(1, 1, 1, 0.7 * col.a))
		"calice":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.75, -s * 0.85), c + Vector2(s * 0.75, -s * 0.85), c + Vector2(s * 0.45, -s * 0.05), c + Vector2(-s * 0.45, -s * 0.05)]), col)
			g.draw_line(c + Vector2(0, -s * 0.05), c + Vector2(0, s * 0.7), col, maxf(1.0, s * 0.2))
			g.draw_rect(Rect2(c + Vector2(-s * 0.5, s * 0.65), Vector2(s, s * 0.25)), col)
			g.draw_rect(Rect2(c + Vector2(-s * 0.6, -s * 0.75), Vector2(s * 1.2, s * 0.25)), Color(0.85, 0.15, 0.25, col.a))
		"pena":
			g.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s), c + Vector2(-s * 0.4, s * 0.1), c + Vector2(s * 0.2, -s * 0.6), c + Vector2(s * 0.9, -s), c + Vector2(s * 0.6, -s * 0.2), c + Vector2(0, s * 0.4)]), col)
			g.draw_line(c + Vector2(-s * 0.85, s * 1.05), c + Vector2(s * 0.7, -s * 0.75), dark, maxf(1.0, s * 0.08))
		"sol":
			for k in range(10):
				var a := TAU * k / 10.0
				g.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.6, c + Vector2(cos(a), sin(a)) * s, col, maxf(1.0, s * 0.14))
			g.draw_circle(c, s * 0.5, col)
		"trevo":
			for k in range(4):
				var a := PI * 0.25 + TAU * k / 4.0
				g.draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.42, s * 0.4, col)
			g.draw_line(c, c + Vector2(s * 0.35, s), col.darkened(0.25), maxf(1.0, s * 0.14))
		"coringa":
			var cr := Rect2(c - Vector2(s * 0.65, s * 0.9), Vector2(s * 1.3, s * 1.8))
			g.draw_rect(Rect2(cr.position + Vector2(s * 0.25, -s * 0.12), cr.size), col.darkened(0.4))
			g.draw_rect(cr, col)
			g.draw_rect(cr.grow(-s * 0.12), Color(0.02, 0.05, 0.07, col.a), false, maxf(1.0, s * 0.08))
			UI.title(g, "?", Vector2(cr.position.x, c.y + s * 0.42), int(maxf(8.0, s * 1.2)), Color(0.02, 0.05, 0.07, col.a), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, false)
		_:
			# estrela
			var pts := PackedVector2Array()
			for k in range(10):
				var a := -PI * 0.5 + TAU * k / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * (s if k % 2 == 0 else s * 0.42))
			g.draw_colored_polygon(pts, col)


# ---------------------------------------------------------------- arte das cartas (pixel art)
# Arte própria de cada carta em assets/ui/cartas/<id>.png (384x384, grade 128, fundo transparente).
# Sem o arquivo (ex.: PR ainda sem o upload dos PNGs) cai no ícone genérico do campo "icone",
# então o jogo roda igual antes e depois do upload — só ganha a arte quando o PNG chega.
static var _arte_cache := {}
static var _mini_cache := {}
const ARTE := preload("res://interface/cartas_arte.gd")


# Textura da arte na grade 128: a entrega 384 é reduzida ao carregar (exato, sem perda),
# e assim as 83 cartas ocupam ~5 MB de vídeo em vez de ~83 MB.
static func arte_carta(id: String) -> Texture2D:
	if id == "":
		return null
	if not _arte_cache.has(id):
		var img := _imagem_carta(id)
		_arte_cache[id] = ImageTexture.create_from_image(ARTE.para_grade_rapido(img)) if img != null else null
	return _arte_cache[id]


# Mini 32x32 para microícone (HUD, placar, pódio): média 4x4 com borda dura.
# Onde mudar o tamanho: data/cartas_arte.json (lado_mini, mini_abaixo_de_px).
static func arte_carta_mini(id: String) -> Texture2D:
	if id == "":
		return null
	if not _mini_cache.has(id):
		# variante simplificada desenhada à mão (assets/ui/cartas/mini/<id>.png, 32x32) ganha da automática
		var feita := ARTE.ler_mini(id)
		if feita != null:
			_mini_cache[id] = ImageTexture.create_from_image(feita)
		else:
			var img := _imagem_carta(id)
			_mini_cache[id] = ImageTexture.create_from_image(ARTE.mini(ARTE.para_grade_rapido(img))) if img != null else null
	return _mini_cache[id]


static func _imagem_carta(id: String) -> Image:
	var path := "res://assets/ui/cartas/%s.png" % id
	var img: Image = null
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path)
		if t != null:
			img = t.get_image()
	if img == null and FileAccess.file_exists(path):
		# arquivo ainda não importado pelo editor: lê o PNG direto (mesmo truque do mundo/fx.gd)
		img = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


# Desenha a arte da carta centrada, com "tamanho" de lado. Devolve false se a carta não tem arte.
static func desenhar_arte(g, c: Dictionary, centro: Vector2, tamanho: float, alfa: float = 1.0) -> bool:
	var tex := arte_carta(str(c.get("id", "")))
	if tex == null:
		return false
	g.draw_texture_rect(tex, Rect2(centro - Vector2(tamanho, tamanho) * 0.5, Vector2(tamanho, tamanho)),
		false, Color(1, 1, 1, alfa))
	return true


# Ícone pequeno da carta (HUD, build, placar, pódio): arte se existir, senão o ícone genérico.
# "s" segue a escala do icon() genérico; a arte entra um pouco maior para caber na caixinha.
static func icon_carta(g, c: Dictionary, centro: Vector2, s: float, col: Color) -> void:
	var lado := s * 2.6
	if lado < float(ARTE.cfg().get("mini_abaixo_de_px", 48)):
		var tm := arte_carta_mini(str(c.get("id", "")))
		if tm != null:
			g.draw_texture_rect(tm, Rect2(centro - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false, Color(1, 1, 1, col.a))
			return
	if not desenhar_arte(g, c, centro, lado, col.a):
		icon(g, str(c.get("icone", "estrela")), centro, s, col)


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
		UI.simbolo(g, "magico", Vector2(732, 108), 14.0, a)
		UI.text(g, "COMBOS DESCOBERTOS  %d/%d" % [cd[0], cd[1]], Vector2(740, 112), 11, Color(0.95, 0.65, 1.0, a), HORIZONTAL_ALIGNMENT_RIGHT, 200.0, true)
	UI.text(g, "1-4 ou clique: pegar   ·   ←/→ e ENTER: escolher com o teclado   ·   R: sortear de novo (2 por rodada)   ·   controle: D-pad, A pega, Y sorteia", Vector2(0, 598), 10, Color(0.55, 0.7, 0.72, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	_sets(g, me, Rect2(526, 498, 394, 92), hov_fam)
	if not UI.CONTA.detalhe():
		UI.text(g, "Segure CTRL: o que a carta muda no seu herói", Vector2(60, 476), 11, ca(CREAM, 0.8 * a), HORIZONTAL_ALIGNMENT_LEFT, 285.0)


static func _header(g, a: float) -> void:
	UI.title(g, "RODADA %d" % g.rodada, Vector2(0, 52), 38, ca(CREAM, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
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
	# evento do round
	var ev: Dictionary = g.evento
	if not ev.is_empty():
		var col := arr_col(ev.get("cor", []), GOLD)
		var r := Rect2(220, 94, 520, 52)
		var sl := 14.0
		var shape := PackedVector2Array([r.position + Vector2(sl, 0), Vector2(r.end.x, r.position.y), Vector2(r.end.x - sl, r.end.y), Vector2(r.position.x, r.end.y)])
		g.draw_colored_polygon(shape, Color(col.r * 0.18, col.g * 0.18, col.b * 0.18, 0.95 * a))
		outline(g, shape, ca(col, 0.8 * a), 1.5)
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
		g.draw_circle(r.position + Vector2(36, 26), 15.0, Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, a))
		g.draw_arc(r.position + Vector2(36, 26), 15.0 + pulse * 2.0, 0.0, TAU, 28, ca(col, (0.4 + 0.4 * pulse) * a), 1.5)
		icon(g, str(ev.get("icone", "estrela")), r.position + Vector2(36, 26), 9.0, ca(col.lightened(0.3), a))
		UI.text(g, "EVENTO DA RODADA", Vector2(r.position.x + 60, r.position.y + 12), 10, ca(col, a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		UI.title(g, str(ev.get("nome", "")).to_upper(), Vector2(r.position.x + 60, r.position.y + 28), 15, ca(CREAM, a), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
		texto_cabe(g, str(ev.get("desc", "")), Vector2(r.position.x + 60, r.position.y + 41), 12, ca(Color(0.85, 0.9, 0.9), a), r.size.x - 80.0)
	elif g.crown != null:
		var who: String = "VOCÊ USA A COROA: TODOS QUEREM SUA CABEÇA" if g.crown == g.P[0] else "%s USA A COROA  ·  DERRUBE PARA +%d PONTOS" % [g.crown.pname.to_upper(), int(g.ccfg("pontos_por_derrubar_coroa", 2))]
		icon(g, "coroa", Vector2(480, 112), 8.0, ca(GOLD, a))
		UI.text(g, who, Vector2(0, 136), 12, ca(GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)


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
		texto_cabe(g, "%dº %s" % [g.ffa_rank(m), m.pname], Vector2(row.position.x + 28, ry + 15), 11, Color(0.85, 0.9, 0.9, k), 78.0)
		icon_carta(g, c, Vector2(row.position.x + 116, ry + 10.5), 6.0, ca(fcol.lightened(0.3), k))
		texto_cabe(g, str(c.get("nome", "")), Vector2(row.position.x + 127, ry + 15), 11, ca(col.lightened(0.25), k), 106.0)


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
	# arte própria da carta (assets/ui/cartas/<id>.png); sem arquivo, ícone genérico como antes
	if not desenhar_arte(g, c, ac + Vector2(0, bob), 104.0, al):
		icon(g, str(c.get("icone", "estrela")), ac + Vector2(2, 3 + bob), 30.0, Color(0, 0, 0, 0.5 * al))
		icon(g, str(c.get("icone", "estrela")), ac + Vector2(0, bob), 30.0, Color(fcol.lightened(0.35).r, fcol.lightened(0.35).g, fcol.lightened(0.35).b, al))
	g.draw_rect(art, Color(fcol.r, fcol.g, fcol.b, 0.45 * al), false, 1.0)
	# topo: raridade com gemas
	var gems := rar_gems(rar)
	for k in range(gems):
		UI.gem(g, Vector2(inner.position.x + 14 + k * 10, inner.position.y + 11), 3.5, ca(col, al))
	var rotulo_rar := rar_name(rar)
	if c.get("herois", []).size() == 1:
		rotulo_rar += " · " + str({"war": "VALERON", "arc": "LYRA", "mag": "THALION", "dk": "NYXAR", "brom": "MAGNUS", "ves": "VESPER"}.get(str(c["herois"][0]), ""))
	UI.text(g, rotulo_rar, Vector2(inner.position.x, inner.position.y + 15), 11, ca(col.lightened(0.2), al), HORIZONTAL_ALIGNMENT_RIGHT, inner.size.x - 10.0, true)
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
		UI.simbolo(g, "estrela", Vector2(band.position.x + 12, band.position.y + 9), 14.0, al)
		UI.text(g, "ATIVA CONJUNTO %s (%d)" % [fam_name(g, fam).to_upper(), cj["depois"]], Vector2(band.position.x, band.position.y + 13), 11, ca(CREAM, al), HORIZONTAL_ALIGNMENT_CENTER, band.size.x, true)
	# faixa "combo secreto" no topo da janela (não conta qual: só que esta carta fecha um)
	if not CARTAS.completa_combo(g, me, c).is_empty():
		var cb_r := Rect2(art.position.x, art.position.y, art.size.x, 18)
		var cp := 0.6 + 0.4 * sin(ms * 7.0)
		g.draw_rect(cb_r, Color(0.32, 0.12, 0.42, 0.95 * al))
		g.draw_rect(cb_r, Color(0.95, 0.6, 1.0, cp * al), false, 1.0)
		UI.simbolo(g, "magico", Vector2(cb_r.position.x + 12, cb_r.position.y + 9), 14.0, al)
		UI.simbolo(g, "magico", Vector2(cb_r.end.x - 12, cb_r.position.y + 9), 14.0, al)
		UI.text(g, "COMPLETA UM COMBO SECRETO", Vector2(cb_r.position.x, cb_r.position.y + 13), 11, ca(Color(1.0, 0.85, 1.0), al), HORIZONTAL_ALIGNMENT_CENTER, cb_r.size.x, true)
		for k in range(4):
			var an := ms * 2.0 + TAU * k / 4.0
			g.draw_rect(Rect2(ac + Vector2(cos(an) * 44.0, sin(an) * 30.0) - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.95, 0.6, 1.0, 0.8 * al))
	# nome e família
	UI.title(g, str(c.get("nome", "")), Vector2(inner.position.x + 4, art.end.y + 25), tam_que_cabe(UI.IDIOMA.t(str(c.get("nome", ""))), 19 if str(c.get("nome", "")).length() < 18 else 16, inner.size.x - 8.0, 10, UI.title_font()), ca(CREAM, al), HORIZONTAL_ALIGNMENT_CENTER, inner.size.x - 8.0)
	var ft := ("%s  %d → %d" % [fam_name(g, fam).to_upper(), cj["antes"], cj["depois"]]) if lv == 0 else "%s  ·  SOBE DE NÍVEL" % fam_name(g, fam).to_upper()
	ft = UI.IDIOMA.t(ft)
	var ftam := tam_que_cabe(ft, 11, inner.size.x - 34.0)
	var fw := UI.body_font().get_string_size(ft, HORIZONTAL_ALIGNMENT_LEFT, -1, ftam).x + 22.0
	var chip := Rect2(r.get_center().x - fw * 0.5, art.end.y + 32, fw, 15)
	g.draw_rect(chip, Color(fcol.r * 0.2, fcol.g * 0.2, fcol.b * 0.2, al))
	g.draw_rect(chip, Color(fcol.r, fcol.g, fcol.b, 0.7 * al), false, 1.0)
	icon(g, str(g.CARD_FAM.get(fam, {}).get("icone", "estrela")), chip.position + Vector2(9, 7.5), 4.5, ca(fcol, al))
	UI.text(g, ft, Vector2(chip.position.x + 16, chip.position.y + 11.5), ftam, ca(fcol.lightened(0.25), al))
	# efeitos: número grande colorido + rótulo
	var y := art.end.y + 66.0
	# CTRL: em vez da % da carta, mostra o que ela muda no SEU herói (antes → depois)
	var no_heroi: bool = UI.CONTA.detalhe() and me != null
	if no_heroi:
		_no_seu_heroi(g, UI.CONTA.comparar(g, me, c), inner, y, al)
	var lines: Array = [] if no_heroi else CARTAS.linhas(g, CARTAS.efeitos_da_carta(c, str(g.P[0].cls) if not g.P.is_empty() else ""))
	var lay := layout_efeitos(lines, inner.size.x, inner.end.y - PE_EFEITOS - y)
	for it in lay["itens"]:
		var ln: Dictionary = it["ln"]
		var ly: float = y + float(it["y"])
		var tam := int(it["tam"])
		var lx: float = inner.position.x + float(it["x"])
		if ln["v"] == "":
			UI.simbolo(g, "verdadeiro" if ln["bom"] else "check", Vector2(inner.position.x + 14, ly - 4), 14.0, al)
		else:
			UI.title(g, ln["v"], Vector2(inner.position.x + 6, ly + 1), 15, ca(GOOD if ln["bom"] else BAD, al), HORIZONTAL_ALIGNMENT_RIGHT, 50.0, false)
		for k in range(it["linhas"].size()):
			g.draw_string(UI.body_font(), Vector2(lx, ly + k * UI.body_font().get_height(tam)), it["linhas"][k], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, ca(CREAM, al))
	y += float(lay["fim"]) + 19.0
	# lore no pé da carta
	var lore := UI.IDIOMA.t(str(c.get("lore", "")))
	if lore != "" and not no_heroi and y < inner.end.y - 58:
		g.draw_line(Vector2(inner.position.x + 30, inner.end.y - 42), Vector2(inner.end.x - 30, inner.end.y - 42), Color(col.r, col.g, col.b, 0.3 * al), 1.0)
		g.draw_multiline_string(UI.body_font(), Vector2(inner.position.x + 10, inner.end.y - 28), lore, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x - 20.0, 11, 2, Color(0.62, 0.72, 0.74, al))
	# borda (mais grossa no hover) e brilho correndo nas lendárias
	outline(g, sh, ca(col, al), 3.0 if hover or chosen else 2.0)
	outline(g, ish, Color(col.r, col.g, col.b, 0.35 * al), 1.0)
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


# linhas "Dano · Q   180 → 202" dentro da carta, enquanto o jogador segura CTRL
static func _no_seu_heroi(g, linhas: Array, inner: Rect2, y0: float, al: float) -> void:
	var x := inner.position.x + 8.0
	var w := inner.size.x - 16.0
	UI.text(g, "NO SEU HERÓI", Vector2(x, y0 - 2.0), 10, ca(GOLD, al), HORIZONTAL_ALIGNMENT_LEFT, w, true)
	var espaco := inner.end.y - 12.0 - (y0 + 14.0)
	var passo := clampf(espaco / maxf(1.0, float(linhas.size())), 13.0, 18.0)
	var cabem := int(espaco / passo) + 1
	var y := y0 + 14.0
	for i in range(mini(linhas.size(), cabem)):
		var ln: Dictionary = linhas[i]
		if i == cabem - 1 and linhas.size() > cabem:
			UI.text(g, "+%d" % (linhas.size() - i), Vector2(x, y), 11, ca(CREAM, al), HORIZONTAL_ALIGNMENT_RIGHT, w)
			break
		var valor := str(ln["d"]) if ln["a"] == "" else "%s → %s" % [ln["a"], ln["d"]]
		var f := UI.body_font()
		var vw := f.get_string_size(valor, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 4.0
		var tam := 12
		while tam > 9 and f.get_string_size(str(ln["r"]), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > w - vw - 4.0:
			tam -= 1
		g.draw_string(f, Vector2(x, y), str(ln["r"]), HORIZONTAL_ALIGNMENT_LEFT, w - vw - 4.0, tam, ca(CREAM, al))
		g.draw_string(f, Vector2(x + w - vw, y), valor, HORIZONTAL_ALIGNMENT_RIGHT, vw, 12, ca(GOOD if ln["bom"] else BAD, al))
		y += passo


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
	UI.title(g, "SORTEAR DE NOVO", Vector2(rr.position.x + 16, rr.position.y + 22), 14, tc, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	# contador de rerolls do round: bolinhas cheias são os que ainda restam
	var maximo: int = maxi(g.card_rolls_max, g.card_rolls)
	for i in range(mini(maximo, 5)):
		var centro := Vector2(rr.position.x + 168.0 + i * 16.0, rr.position.y + 16.0)
		if i < g.card_rolls:
			g.draw_circle(centro, 5.0, tc)
		else:
			g.draw_arc(centro, 5.0, 0.0, TAU, 20, tc, 1.5)
	UI.text(g, "R  ·  %d/%d" % [g.card_rolls, maximo], Vector2(rr.position.x, rr.position.y + 21), 12, tc, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 18.0)


# painel "SUA BUILD": as cartas que você já tem
static func _build(g, me, box: Rect2) -> void:
	g.draw_rect(box, Color(0.02, 0.07, 0.085, 0.88))
	g.draw_rect(box, Color(TEAL, 0.4), false, 1.0)
	UI.title(g, "SUA BUILD", Vector2(box.position.x + 12, box.position.y + 18), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	UI.text(g, "%d carta%s" % [me.cards.size(), "" if me.cards.size() == 1 else "s"], Vector2(box.position.x + 92, box.position.y + 17), 11, Color(0.6, 0.78, 0.8))
	if me.cards.is_empty():
		UI.text(g, "Sua primeira carta começa a build. 3 da mesma família: bônus.", Vector2(box.position.x + 12, box.position.y + 46), 12, Color(0.7, 0.82, 0.84), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 24.0)
		return
	# cartas repetidas aparecem uma vez só, com o nível (x2, x3)
	var unicas: Array = []
	for id in me.cards:
		if not unicas.has(id):
			unicas.append(id)
	var gr := grade_build(unicas.size(), box)
	for i in range(gr["rects"].size()):
		var cr: Rect2 = gr["rects"][i]
		var base := cr.get_center().y + 4.0
		if i == gr["rects"].size() - 1 and int(gr["sobra"]) > 0:
			UI.text(g, "+%d" % int(gr["sobra"]), Vector2(cr.position.x, base), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
			break
		var cd: Dictionary = g.card_by_id(unicas[i])
		var lv := CARTAS.nivel(me, str(unicas[i]))
		var col := rar_col(str(cd.get("raridade", "comum")))
		var fcol := fam_col(g, str(cd.get("familia", "")))
		var shp := chamfer(cr, 5.0)
		g.draw_colored_polygon(shp, Color(fcol.r * 0.16, fcol.g * 0.16, fcol.b * 0.16, 0.95))
		outline(g, shp, Color(col, 0.8), 1.0)
		if lv > 1:
			UI.title(g, "x%d" % lv, Vector2(cr.end.x - 22, base), 12, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 18.0, false)
		icon_carta(g, cd, Vector2(cr.position.x + 13, cr.get_center().y), minf(7.0, cr.size.y * 0.3), fcol.lightened(0.3))
		texto_cabe(g, str(cd.get("nome", "")), Vector2(cr.position.x + 25, base), 11, CREAM, cr.size.x - (28.0 if lv <= 1 else 48.0))


# onde fica cada carta do "SUA BUILD": até 8 em duas fileiras; mais que isso, três fileiras mais baixas.
# Nada passa do painel: o que não couber vira "+N" no último lugar ("sobra").
static func grade_build(n: int, box: Rect2) -> Dictionary:
	var cols := 4 if n <= 12 else 5
	var fileiras := 2 if n <= 8 else 3
	var passo := Vector2((box.size.x - 14.0) / cols, 30.0 if fileiras == 2 else 21.0)
	var tam := Vector2(passo.x - 6.0, 25.0 if fileiras == 2 else 18.0)
	var cabem := mini(n, cols * fileiras)
	var rects: Array = []
	for i in range(cabem):
		rects.append(Rect2(box.position + Vector2(10.0 + (i % cols) * passo.x, 26.0 + int(i / cols) * passo.y), tam))
	return {"rects": rects, "sobra": n - cabem + 1 if n > cabem else 0}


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
		UI.text(g, "Nenhum ainda. Passe o mouse numa carta.", Vector2(box.position.x + 12, box.position.y + 46), 12, Color(0.7, 0.82, 0.84), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 24.0)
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
		texto_cabe(g, fam_name(g, fam).to_upper(), Vector2(row.position.x + 22, row.position.y + 14), 12, fcol.lightened(0.2), 70.0)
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
				txt = "%d: " % d[0] + ", ".join(CARTAS.linhas(g, d[1]).map(func(l): return (l["v"] + " " + l["r"]).strip_edges()))
				tc = GOOD
		texto_cabe(g, txt, Vector2(row.position.x + 100 + top * 11 + 6, row.position.y + 14), 11, tc, row.size.x - 110.0 - top * 11.0)
		y += 20.0
