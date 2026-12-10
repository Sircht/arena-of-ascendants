extends RefCounted
# VISUAL DOS BUFFS DO MAPA (Fúria, Vento e Vida/Regeneração).
# - draw_ponto: o pedestal de pedra com anéis de energia girando e o ícone flutuando e brilhando.
#   Quando o buff já foi pego, o pedestal fica apagado e um arco mostra quanto falta para voltar.
# - draw_pegou: o efeito em volta do herói logo depois de pegar (meias-luas girando e subindo,
#   ícone subindo acima da cabeça). Usa o tempo do buff no lutador, então aparece igual na rede.
# A regra (onde nasce, quanto dura, o que dá) continua no main.gd e no data/balance.json ("buffs").
# Cores de cada buff: COR logo abaixo.

const COR := {
	"dano": Color(1.0, 0.36, 0.2),
	"vel": Color(0.4, 0.85, 1.0),
	"regen": Color(0.3, 1.0, 0.62),
}
const PEGOU_DUR := 1.1   # segundos do efeito em volta do herói depois de pegar

const PEDRA_TOPO := Color(0.36, 0.41, 0.46)
const PEDRA_LADO := Color(0.2, 0.23, 0.27)
const PEDRA_BORDA := Color(0.09, 0.1, 0.13)


static func cor(tipo: String) -> Color:
	return COR.get(tipo, Color(0.8, 0.8, 0.8))


# losango achatado (2.5D) com lateral: uma laje do pedestal
static func _laje(ci: CanvasItem, c: Vector2, w: float, h: float, alt: float, topo: Color, lado: Color) -> void:
	var l := c + Vector2(-w, 0)
	var r := c + Vector2(w, 0)
	var t := c + Vector2(0, -h)
	var b := c + Vector2(0, h)
	var dn := Vector2(0, alt)
	ci.draw_colored_polygon(PackedVector2Array([l, b, b + dn, l + dn]), lado.darkened(0.15))
	ci.draw_colored_polygon(PackedVector2Array([b, r, r + dn, b + dn]), lado)
	ci.draw_colored_polygon(PackedVector2Array([l, t, r, b]), topo)
	ci.draw_polyline(PackedVector2Array([l, t, r, r + dn, b + dn, l + dn, l]), PEDRA_BORDA, 1.0)
	ci.draw_line(l, b, PEDRA_BORDA, 1.0)
	ci.draw_line(b, r, PEDRA_BORDA, 1.0)
	ci.draw_line(b, b + dn, PEDRA_BORDA, 1.0)


# ícone do buff em pixel: contorno escuro, cor e um brilho branco
static func _icone(ci: CanvasItem, tipo: String, p: Vector2, col: Color, a: float, esc: float = 1.0) -> void:
	var esc_borda := Color(0.03, 0.06, 0.06, a)
	var claro := Color(col.lightened(0.35), a)
	var branco := Color(1, 1, 1, a * 0.85)
	match tipo:
		"regen":
			# cruz de vida
			var s := 5.0 * esc
			var L := 13.0 * esc
			for k in [[s + 2.0, L + 2.0, esc_borda], [s, L, claro]]:
				var ww: float = k[0]
				var hh: float = k[1]
				ci.draw_rect(Rect2(p.x - ww, p.y - hh, ww * 2.0, hh * 2.0), k[2])
				ci.draw_rect(Rect2(p.x - hh, p.y - ww, hh * 2.0, ww * 2.0), k[2])
			ci.draw_rect(Rect2(p.x - s + 2.0, p.y - L + 2.0, 3.0 * esc, L - 2.0), branco)
		"dano":
			# espada para baixo
			var poly := PackedVector2Array([p + Vector2(-3, -14) * esc, p + Vector2(3, -14) * esc, p + Vector2(3, 6) * esc, p + Vector2(0, 11) * esc, p + Vector2(-3, 6) * esc])
			ci.draw_colored_polygon(poly, claro)
			ci.draw_polyline(poly + PackedVector2Array([poly[0]]), esc_borda, 2.0)
			ci.draw_rect(Rect2(p.x - 9.0 * esc, p.y - 16.0 * esc, 18.0 * esc, 4.0 * esc), esc_borda)
			ci.draw_rect(Rect2(p.x - 8.0 * esc, p.y - 15.0 * esc, 16.0 * esc, 2.0 * esc), Color(col.darkened(0.1), a))
			ci.draw_rect(Rect2(p.x - 2.0 * esc, p.y - 22.0 * esc, 4.0 * esc, 6.0 * esc), esc_borda)
			ci.draw_line(p + Vector2(-1, -12) * esc, p + Vector2(-1, 4) * esc, branco, 1.0)
		"vel":
			# duas setas para cima
			for k in range(2):
				var y0 := p.y + (7.0 - k * 11.0) * esc
				var tri := PackedVector2Array([Vector2(p.x, y0 - 9.0 * esc), Vector2(p.x + 11.0 * esc, y0 + 3.0 * esc), Vector2(p.x + 5.0 * esc, y0 + 3.0 * esc), Vector2(p.x, y0 - 2.0 * esc), Vector2(p.x - 5.0 * esc, y0 + 3.0 * esc), Vector2(p.x - 11.0 * esc, y0 + 3.0 * esc)])
				ci.draw_colored_polygon(tri, claro)
				ci.draw_polyline(tri + PackedVector2Array([tri[0]]), esc_borda, 1.5)
		_:
			ci.draw_circle(p, 8.0 * esc, claro)


# pedestal + energia + ícone. b = {tipo, x, y, t, ativo}; respawn = segundos até voltar
static func draw_ponto(ci: CanvasItem, b: Dictionary, tempo: float, respawn: float) -> void:
	var c := Vector2(float(b["x"]), float(b["y"]))
	var ativo := bool(b.get("ativo", false))
	var tipo := str(b.get("tipo", ""))
	var col := cor(tipo) if ativo else Color(0.55, 0.65, 0.7)
	var base := c + Vector2(0, 10)
	# brilho no chão em 3 degraus (visível de longe)
	if ativo:
		var pul := 0.85 + 0.15 * sin(tempo * 4.0)
		ci.draw_set_transform(base, 0.0, Vector2(1.0, 0.5))
		for i in range(3):
			ci.draw_circle(Vector2.ZERO, (72.0 - i * 18.0) * pul, Color(col, 0.12 + 0.08 * i))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# pedestal: duas lajes de pedra
	_laje(ci, base, 36.0, 17.0, 8.0, PEDRA_TOPO.darkened(0.1), PEDRA_LADO)
	_laje(ci, base + Vector2(0, -8), 24.0, 11.0, 7.0, PEDRA_TOPO, PEDRA_LADO.lightened(0.05))
	var topo := base + Vector2(0, -8)
	if not ativo:
		# apagado: arco mostrando o tempo até voltar
		var falta := clampf(float(b.get("t", 0.0)) / maxf(0.1, respawn), 0.0, 1.0)
		ci.draw_set_transform(topo, 0.0, Vector2(1.0, 0.45))
		ci.draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 24, Color(0.05, 0.08, 0.1, 0.5), 3.0)
		if falta < 1.0:
			ci.draw_arc(Vector2.ZERO, 18.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - falta), 24, Color(0.6, 0.85, 0.9, 0.7), 3.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	# frestas acesas na pedra
	ci.draw_line(base + Vector2(-22, 7), base + Vector2(-10, 14), Color(col, 0.8), 2.0)
	ci.draw_line(base + Vector2(12, 9), base + Vector2(22, 4), Color(col, 0.7), 2.0)
	# coluna de luz fraca
	ci.draw_rect(Rect2(topo.x - 14.0, topo.y - 70.0, 28.0, 70.0), Color(col, 0.13))
	ci.draw_rect(Rect2(topo.x - 6.0, topo.y - 70.0, 12.0, 70.0), Color(col, 0.16))
	# anéis de energia girando em alturas diferentes (meias-voltas que correm em volta)
	for i in range(3):
		var h := topo + Vector2(0, -4.0 - i * 9.0)
		var r := 24.0 - i * 3.5
		var a0 := tempo * (2.2 + i * 0.9) * (1.0 if i % 2 == 0 else -1.0) + i * 2.0
		ci.draw_set_transform(h, 0.0, Vector2(1.0, 0.38))
		ci.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(col, 0.35), 3.0)
		ci.draw_arc(Vector2.ZERO, r, a0, a0 + 2.2, 16, Color(col.lightened(0.25), 0.95), 5.0)
		ci.draw_arc(Vector2.ZERO, r, a0 + 0.3, a0 + 1.6, 10, Color(1, 1, 1, 0.7), 2.0)
		ci.draw_arc(Vector2.ZERO, r, a0 + PI, a0 + PI + 1.0, 8, Color(col, 0.7), 3.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# ícone flutuando com auréola
	var bob := sin(tempo * 3.0 + c.x * 0.01) * 3.0
	var p := topo + Vector2(0, -52.0 + bob)
	ci.draw_circle(p, 30.0, Color(col, 0.14))
	ci.draw_circle(p, 22.0, Color(col, 0.2))
	ci.draw_circle(p, 15.0, Color(0.03, 0.08, 0.08, 0.35))
	_icone(ci, tipo, p, col, 1.0, 1.45)
	# faíscas subindo em volta
	for k in range(4):
		var f := fmod(tempo * 0.6 + k * 0.25, 1.0)
		var ang := k * 1.7 + tempo * 1.3
		var q := topo + Vector2(cos(ang) * 22.0, -8.0 - f * 66.0 + sin(ang) * 6.0)
		var s := 4.0 if k % 2 == 0 else 3.0
		ci.draw_rect(Rect2(q.floor() - Vector2(s, s) * 0.5, Vector2(s, s)), Color(col.lightened(0.3), 1.0 - f))


# tempo desde que pegou cada buff (usa o tempo restante do lutador; < 0 = não acabou de pegar)
static func _desde(t_restante: float, duracao: float) -> float:
	if t_restante <= 0.0:
		return -1.0
	var d := duracao - t_restante
	return d if d >= 0.0 and d < PEGOU_DUR else -1.0


# efeito em volta do herói que acabou de pegar um buff (desenhado na frente dele)
static func draw_pegou(ci: CanvasItem, m, BC: Dictionary) -> void:
	if m.hp <= 0.0:
		return
	var lista := [
		["dano", _desde(m.buff_dano_t, float(BC.get("dano", {}).get("duracao", 12.0)))],
		["vel", _desde(m.buff_vel_t, float(BC.get("velocidade", {}).get("duracao", 12.0)))],
		["regen", _desde(m.regen_t, float(BC.get("regeneracao", {}).get("duracao", 10.0)))],
	]
	for it in lista:
		var dt: float = it[1]
		if dt < 0.0:
			continue
		var tipo: String = it[0]
		var col := cor(tipo)
		var p := dt / PEGOU_DUR
		var a := 1.0 - p * p
		var foot := Vector2(m.x, m.y + 16.0)
		# anel no chão abrindo
		ci.draw_set_transform(foot, 0.0, Vector2(1.0, 0.45))
		ci.draw_arc(Vector2.ZERO, 22.0 + 34.0 * sqrt(p), 0.0, TAU, 32, Color(col, 0.8 * a), 4.0)
		ci.draw_circle(Vector2.ZERO, 34.0, Color(col, 0.2 * a))
		# meias-luas girando em volta do corpo e subindo
		for k in range(3):
			var h := foot + Vector2(0, -6.0 - k * 16.0 - p * 30.0)
			var ang := p * TAU * 1.6 + k * TAU / 3.0
			ci.draw_set_transform(h, 0.0, Vector2(1.0, 0.42))
			ci.draw_arc(Vector2.ZERO, 32.0 - k * 3.0, ang, ang + 1.4, 14, Color(col, 0.45 * a), 10.0)
			ci.draw_arc(Vector2.ZERO, 32.0 - k * 3.0, ang, ang + 1.3, 14, Color(col.lightened(0.3), a), 5.0)
			ci.draw_arc(Vector2.ZERO, 32.0 - k * 3.0, ang + 0.15, ang + 1.0, 8, Color(1, 1, 1, 0.8 * a), 2.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# ícone subindo acima da cabeça
		var ic := Vector2(m.x, m.y - 62.0 - 30.0 * p)
		ci.draw_circle(ic, 20.0, Color(col, 0.25 * a))
		_icone(ci, tipo, ic, col, a, 1.1)
		# faíscas subindo
		for k in range(5):
			var f := fmod(p * 1.4 + k * 0.2, 1.0)
			var q := Vector2(m.x + sin(k * 2.3) * 18.0, foot.y - 8.0 - f * 64.0)
			ci.draw_rect(Rect2(q.floor() - Vector2(1.5, 1.5), Vector2(3, 3)), Color(col.lightened(0.3), a * (1.0 - f)))
