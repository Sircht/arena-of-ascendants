extends RefCounted
# Atmosfera da arena (tudo em pixel art, desenhado em coordenadas da tela):
# rajadas de vento (traços que cruzam a tela), folhas levadas pelo vento e poeira/pólen flutuando.

const WIND := Vector2(1.0, 0.18)   # mesma direção das sombras das nuvens
var streaks: Array = []
var leaves: Array = []
var motes: Array = []
var gust_t := 2.0
var rng := RandomNumberGenerator.new()
# tipo de clima do mapa: ilha (padrão), folhas, neve, cinzas, areia (no JSON do mapa: "clima": {"particula": "neve"})
var kind := ""
var fall_t := 0.0


func _init() -> void:
	rng.randomize()
	set_kind("ilha")


func mote(vx: float, vy: float, size: float, col: Color, glow: bool = false, wob: float = 4.0) -> Dictionary:
	return {"x": rng.randf_range(0, 980), "y": rng.randf_range(0, 620), "vx": vx, "vy": vy, "sz": size, "col": col,
		"glow": glow, "wob": wob, "ph": rng.randf() * TAU}


func set_kind(k: String) -> void:
	if k == kind:
		return
	kind = k
	motes.clear()
	leaves.clear()
	streaks.clear()
	match k:
		"folhas":
			# vagalumes verdes-amarelados flutuando + folhas caindo da copa das árvores
			for i in range(26):
				motes.append(mote(rng.randf_range(-6, 6), rng.randf_range(-8, -2), 2.0, Color(0.8, 1.0, 0.45), true, 10.0))
			for i in range(16):
				motes.append(mote(rng.randf_range(4, 10), rng.randf_range(-3, 2), 2.0, Color(1, 0.95, 0.75), false, 4.0))
		"neve":
			for i in range(110):
				var big := rng.randf() < 0.25
				motes.append(mote(rng.randf_range(14, 30), rng.randf_range(28, 60) * (1.4 if big else 1.0), 3.0 if big else 2.0,
					Color(1, 1, 1) if big else Color(0.85, 0.92, 1.0), false, 10.0))
		"cinzas":
			# brasas subindo (laranja, piscando) e cinza caindo devagar
			for i in range(46):
				motes.append(mote(rng.randf_range(-6, 10), rng.randf_range(-55, -22), 2.0,
					[Color(1, 0.55, 0.15), Color(1, 0.8, 0.3), Color(1, 0.3, 0.1)][rng.randi_range(0, 2)], true, 12.0))
			for i in range(34):
				motes.append(mote(rng.randf_range(6, 16), rng.randf_range(10, 22), 2.0, Color(0.55, 0.52, 0.5), false, 6.0))
		"areia":
			for i in range(70):
				motes.append(mote(rng.randf_range(90, 170), rng.randf_range(8, 26), 2.0,
					[Color(0.95, 0.82, 0.55), Color(0.85, 0.68, 0.4), Color(1, 0.92, 0.7)][rng.randi_range(0, 2)], false, 3.0))
		_:
			for i in range(34):
				var sp := rng.randf_range(4.0, 14.0)
				motes.append(mote(WIND.x * sp, WIND.y * sp - 3.0, 2.0, [Color(1, 0.95, 0.75), Color(0.95, 1, 0.8), Color(1, 1, 1)][rng.randi_range(0, 2)]))


func gust() -> void:
	# uma rajada: 3 a 6 traços juntos, alguns com folhas
	var y0 := rng.randf_range(40.0, 520.0)
	var x0 := rng.randf_range(-300.0, -60.0)
	for i in range(rng.randi_range(3, 6)):
		streaks.append({"x": x0 + rng.randf_range(-120.0, 60.0), "y": y0 + rng.randf_range(-60.0, 60.0),
			"len": rng.randf_range(40.0, 120.0), "v": rng.randf_range(520.0, 760.0), "t": 0.0,
			"life": rng.randf_range(1.2, 2.0), "amp": rng.randf_range(2.0, 7.0), "ph": rng.randf() * TAU})
	if not kind in ["ilha", "folhas"]:
		return
	for i in range(rng.randi_range(0, 3)):
		leaves.append({"x": x0 + rng.randf_range(-80.0, 40.0), "y": y0 + rng.randf_range(-40.0, 40.0),
			"v": rng.randf_range(260.0, 380.0), "t": 0.0, "life": 3.2, "ph": rng.randf() * TAU,
			"c": [Color(0.42, 0.62, 0.3), Color(0.72, 0.6, 0.28), Color(0.6, 0.36, 0.2)][rng.randi_range(0, 2)]})


func streak_col() -> Color:
	return {"areia": Color(1, 0.88, 0.62), "cinzas": Color(0.45, 0.42, 0.42), "neve": Color(0.9, 0.96, 1.0)}.get(kind, Color.WHITE)


func update(dt: float) -> void:
	gust_t -= dt
	if gust_t <= 0.0:
		gust()
		gust_t = rng.randf_range(1.0, 2.6) if kind in ["areia", "neve"] else rng.randf_range(2.5, 6.0)
	# floresta: folhas caindo das árvores o tempo todo
	if kind == "folhas":
		fall_t -= dt
		if fall_t <= 0.0:
			fall_t = rng.randf_range(0.25, 0.7)
			leaves.append({"x": rng.randf_range(-60.0, 900.0), "y": -10.0, "v": rng.randf_range(40.0, 90.0), "t": 0.0, "life": 9.0,
				"ph": rng.randf() * TAU, "fall": rng.randf_range(35.0, 60.0),
				"c": [Color(0.42, 0.62, 0.3), Color(0.55, 0.7, 0.28), Color(0.72, 0.6, 0.28), Color(0.6, 0.36, 0.2)][rng.randi_range(0, 3)]})
	for s in streaks:
		s["t"] += dt
		s["x"] += WIND.x * s["v"] * dt
		s["y"] += WIND.y * s["v"] * dt
	streaks = streaks.filter(func(s): return s["t"] < s["life"])
	for l in leaves:
		l["t"] += dt
		l["x"] += WIND.x * l["v"] * dt
		l["y"] += WIND.y * l["v"] * dt + sin(l["t"] * 5.0 + l["ph"]) * 40.0 * dt + float(l.get("fall", 0.0)) * dt
	leaves = leaves.filter(func(l): return l["t"] < l["life"])
	var tt := Time.get_ticks_msec() / 900.0
	for m in motes:
		m["x"] = fposmod(m["x"] + m["vx"] * dt + cos(m["ph"] * 1.3 + tt) * m["wob"] * 0.5 * dt, 980.0)
		m["y"] = fposmod(m["y"] + m["vy"] * dt + sin(m["ph"] + tt) * m["wob"] * dt, 620.0)


func draw(g: CanvasItem, cam_off: Vector2) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	# poeira e pólen: quadradinhos que piscam devagar (mexem um pouco com a câmera, parallax)
	for m in motes:
		var p := Vector2(fposmod(m["x"] - cam_off.x * 0.15, 980.0) - 10.0, fposmod(m["y"] - cam_off.y * 0.15, 620.0) - 10.0)
		var c: Color = m["col"]
		var sz: float = m["sz"]
		if m["glow"]:
			var a := 0.35 + 0.45 * maxf(0.0, sin(t * 2.6 + m["ph"]))
			g.draw_rect(Rect2(p.floor() - Vector2(2, 2), Vector2(sz + 4, sz + 4)), Color(c, a * 0.22))
			g.draw_rect(Rect2(p.floor(), Vector2(sz, sz)), Color(c, a))
		else:
			var a := (0.55 + 0.25 * sin(t * 1.7 + m["ph"])) if kind in ["neve", "areia", "cinzas"] else (0.25 + 0.25 * sin(t * 1.7 + m["ph"]))
			g.draw_rect(Rect2(p.floor(), Vector2(sz, sz)), Color(c, a))
	# vento: linha de pixels com onda leve, aparece e some
	for s in streaks:
		var k: float = s["t"] / s["life"]
		var a := sin(k * PI) * 0.45
		var n := int(s["len"] / 4.0)
		for i in range(n):
			var u := float(i) / float(n)
			var px: float = s["x"] - u * s["len"]
			var py: float = s["y"] + sin(px * 0.03 + s["ph"]) * s["amp"]
			var fade := (1.0 - u) * a
			g.draw_rect(Rect2(Vector2(px, py).floor(), Vector2(4, 2)), Color(streak_col(), fade))
	for l in leaves:
		var k: float = l["t"] / l["life"]
		var a := clampf(minf(k * 6.0, (1.0 - k) * 4.0), 0.0, 1.0)
		var p := Vector2(l["x"], l["y"]).floor()
		var flip := int(l["t"] * 8.0 + l["ph"]) % 2 == 0
		var c: Color = l["c"]
		c.a = a
		g.draw_rect(Rect2(p, Vector2(4, 2) if flip else Vector2(2, 4)), c)
		g.draw_rect(Rect2(p + Vector2(1, 1), Vector2(2, 2)), c.darkened(0.3))
