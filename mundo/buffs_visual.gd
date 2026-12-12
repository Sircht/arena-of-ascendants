extends RefCounted
# Relíquias do santuário. Só lê os pontos e os relógios da simulação.
const OURO := Color("#d69a40")
const LUZ := Color("#ffedac")
const BRONZE := Color("#734126")
const MARFIM := Color("#fff0cb")
const TERRA := Color("#b86242")
const COR := {"dano": Color("#d43529"), "vel": Color("#139fae"), "regen": Color("#26965b")}
const TIPOS := ["dano", "vel", "regen"]
# Rubi em forma de chama, asa de turquesa e coração de jade.
const JOIAS := {
	"dano":
	[
		0,
		-24,
		6,
		-15,
		9,
		-7,
		15,
		-12,
		17,
		1,
		13,
		11,
		0,
		20,
		-13,
		11,
		-17,
		1,
		-15,
		-12,
		-9,
		-7,
		-6,
		-15
	],
	"vel":
	[
		-21,
		-14,
		-7,
		-11,
		0,
		-16,
		7,
		-11,
		21,
		-14,
		17,
		-3,
		12,
		0,
		15,
		1,
		10,
		9,
		0,
		19,
		-10,
		9,
		-15,
		1,
		-12,
		0,
		-17,
		-3
	],
	"regen": [-19, -5, -16, -13, -8, -17, 0, -12, 8, -17, 16, -13, 19, -5, 16, 4, 0, 20, -16, 4],
}
const SELOS := {
	"dano":
	[0, -13, 4, -6, 2, 3, 8, 3, 8, 6, 2, 6, 2, 11, -2, 11, -2, 6, -8, 6, -8, 3, -2, 3, -4, -6],
	"vel": [-10, -5, 0, -10, 10, -5, 8, -1, 0, -5, -8, -1],
	"regen":
	[-3, -10, 3, -10, 3, -4, 10, -4, 10, 2, 3, 2, 3, 9, -3, 9, -3, 2, -10, 2, -10, -4, -3, -4],
}


static func cor(tipo: String) -> Color:
	return COR.get(tipo, MARFIM)


# O canvas desloca a interface para o centro. O chão 3D já foi projetado na tela.
static func _centro(ci, p: Vector2) -> Vector2:
	if ci.render3d:
		return ci.transform.affine_inverse() * (ci.transform * p - ci.scr_off)
	return p


static func _forma(xy: Array, p: Vector2, escala: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		pontos.append(p + Vector2(xy[i], xy[i + 1]) * escala)
	return pontos


static func _joia(ci: CanvasItem, tipo: String, p: Vector2, s: float, a: float) -> void:
	var cor_base := cor(tipo)
	var face := _forma(JOIAS[tipo], p, s)
	ci.draw_colored_polygon(
		_forma(JOIAS[tipo], p + Vector2.DOWN * 1.5 * s, s * 1.16), Color(BRONZE, a)
	)
	ci.draw_colored_polygon(_forma(JOIAS[tipo], p, s * 1.1), Color(LUZ, a))
	for i in range(face.size()):
		var v := face[i]
		var tom := cor_base.lightened(0.36) if v.y < p.y else cor_base.darkened(0.32)
		if v.x > p.x:
			tom = tom.darkened(0.18)
		ci.draw_colored_polygon(
			PackedVector2Array([p, v, face[(i + 1) % face.size()]]), Color(tom, a)
		)
	ci.draw_colored_polygon(_forma(JOIAS[tipo], p, s * 0.77), Color(cor_base.darkened(0.14), a))
	for j in range(2 if tipo == "vel" else 1):
		var selo := _forma(SELOS[tipo], p + Vector2.DOWN * j * 9.0 * s, s)
		ci.draw_colored_polygon(selo, Color(MARFIM, a))
	ci.draw_line(p + Vector2(-12, -9) * s, p + Vector2(-10, -7) * s, Color(LUZ, a), 1.6 * s, true)


# Cornijas octogonais com faces em luz e sombra.
static func _laje(ci: CanvasItem, p: Vector2, r: float, h: float, topo: Color, lado: Color) -> void:
	var v := PackedVector2Array()
	for i in range(8):
		v.append(p + Vector2.from_angle((i - 0.5) * TAU / 8.0) * Vector2(r, r * 0.67))
	var dh := Vector2.DOWN * h
	for i in range(1, 4):
		var face := PackedVector2Array([v[i], v[i + 1], v[i + 1] + dh, v[i] + dh])
		ci.draw_colored_polygon(face, lado.darkened((3 - i) * 0.13))
	ci.draw_colored_polygon(v, topo)


static func draw_ponto(ci, b: Dictionary, tempo: float, respawn: float) -> void:
	var p := _centro(ci, Vector2(b.x, b.y))
	var ativo := bool(b.ativo) and JOIAS.has(b.tipo)
	var tinta := cor(b.tipo) if ativo else OURO
	var cfg: Dictionary = ci.buffs_cfg()
	if ativo:
		var raio := float(cfg.get("raio_coleta", 40.0))
		for i in range(4):
			var ang := i * PI * 0.5
			ci.draw_arc(p, raio, ang + 0.12, ang + 1.45, 16, Color(BRONZE, 0.39), 1.8, true)
			ci.draw_arc(p, raio - 0.7, ang + 0.12, ang + 1.45, 16, Color(LUZ, 0.74), 0.85, true)
			ci.draw_colored_polygon(
				_forma([0, -2, 2, 0, 0, 2, -2, 0], p + Vector2.from_angle(ang) * raio, 1), OURO
			)
	# O canvas é desenhado à frente dos modelos. Sob um herói visível,
	# restam só os encaixes laterais da pedra para não ocultar a silhueta.
	if ci.render3d:
		for m in ci.P:
			var d := Vector2(m.x - b.x, m.y - b.y)
			if absf(d.x) > 39 or d.y < -23 or d.y > 68:
				continue
			if not ci.body_visible(m) or not ci.seen_by(ci.P[0].team, m):
				continue
			for lado in [0, 1]:
				var ang := PI * float(lado)
				ci.draw_arc(p, 27, ang - 0.55, ang + 0.55, 12, Color(BRONZE, 0.5), 4, true)
				ci.draw_arc(p, 27, ang - 0.55, ang + 0.55, 12, Color(MARFIM, 0.9), 2, true)
			if ativo:
				_joia(ci, b.tipo, p + Vector2(0, -51), 0.55, 0.75)
			return
	_laje(ci, p + Vector2(2, 4), 29, 2, Color("#85604680"), Color("#70533c66"))
	_laje(ci, p, 28, 5, Color("#edd1a1"), Color("#aa7955"))
	_laje(ci, p + Vector2.UP * 2, 25, 3, MARFIM, Color("#e0b47b"))
	_laje(ci, p + Vector2.UP * 8, 22, 7, TERRA, Color("#c18563"))
	_laje(ci, p + Vector2.UP * 10, 24, 2, LUZ, OURO)
	_laje(ci, p + Vector2.UP * 13, 25, 3, MARFIM, Color("#e3be8e"))
	var c := p + Vector2.UP * 14
	_laje(ci, c, 18, 1, OURO, BRONZE)
	_laje(ci, c, 15, 1, Color("#a75738"), BRONZE)
	for i in range(8):
		var d := Vector2.from_angle(i * PI / 4.0) * Vector2(1, 0.68)
		ci.draw_line(c + d * 7, c + d * 13, LUZ, 1.5, true)
	ci.draw_circle(c, 5, LUZ)
	ci.draw_colored_polygon(_forma([0, -4, 5, 0, 0, 5, -5, 0], p + Vector2.DOWN * 6, 1), BRONZE)
	ci.draw_colored_polygon(_forma([0, -3, 3, 0, 0, 3, -3, 0], p + Vector2.DOWN * 6, 1), tinta)
	if not ativo:
		var dur := respawn if b.tipo != "" else float(cfg.get("primeiro_spawn", 10.0))
		var carga := clampf(1.0 - float(b.t) / maxf(dur, 0.01), 0, 1)
		ci.draw_set_transform(c, 0, Vector2(1, 0.68))
		ci.draw_arc(Vector2.ZERO, 12, 0, TAU, 40, BRONZE, 4, true)
		if carga > 0.001:
			ci.draw_arc(Vector2.ZERO, 12, -PI / 2, -PI / 2 + TAU * carga, 40, LUZ, 3, true)
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		if carga < 0.88:
			return
		tinta = LUZ
	else:
		var centro := c + Vector2.UP * (32 + 2.5 * sin(tempo * 2.7 + p.x))
		ci.draw_circle(centro, 25, Color(tinta, 0.09))
		_joia(ci, b.tipo, centro, 0.91, 1)
	for i in range(5):
		var f := fposmod(tempo * 0.57 + i * 0.2, 1.0)
		var q := c + Vector2((1 if i % 2 else -1) * (18 + 4 * sin(tempo + i)), -f * 44)
		ci.draw_colored_polygon(
			_forma([0, -3, 1.5, 0, 0, 3, -1.5, 0], q, sin(PI * f)), tinta.lightened(0.45)
		)


# O selo acompanha a duração já replicada. Ocupa a frente dos pés, sem cobrir o corpo.
static func draw_pegou(ci: CanvasItem, m, cfg: Dictionary) -> void:
	if m.hp <= 0:
		return
	var tempos := [m.buff_dano_t, m.buff_vel_t, m.regen_t]
	var chaves := ["dano", "velocidade", "regeneracao"]
	var ativos := 0
	for t in tempos:
		if t > 0:
			ativos += 1
	if ativos == 0:
		return
	var p := _centro(ci, Vector2(m.x, m.y))
	var x := -8.0 * (ativos - 1)
	for i in range(3):
		if tempos[i] <= 0:
			continue
		var tipo: String = TIPOS[i]
		var dt := float(cfg[chaves[i]].duracao) - float(tempos[i])
		var f := clampf(dt / 0.72, 0, 1)
		var q := p + Vector2(x, 23)
		_joia(ci, tipo, q, 0.34 + 0.15 * (1 - f), 1)
		if f < 1:
			for lado in [-1, 1]:
				for k in range(3):
					var v := q + Vector2(float(lado) * (12 + f * 15 + k * 3), -f * (30 + 14 * k))
					ci.draw_colored_polygon(
						_forma([0, -4, 2, 0, 0, 4, -2, 0], v, 1 - f), cor(tipo).lightened(0.3)
					)
		x += 16
