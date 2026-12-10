extends RefCounted
# Painel de ADM (F1 dentro da partida ou da sala de treino, só para contas em data/adm.json).
# Trapaças para testar e um editor de balanceamento ao vivo: mexe nos números do balance.json
# com - / + e o efeito é na hora (vida e velocidade valem no próximo round). "Salvar" grava o arquivo.

const UI := preload("res://interface/ui.gd")
const PANEL := Rect2(626, 56, 326, 500)
const GOLD := Color(0.94, 0.7, 0.29)
const ROWS := 8


static func toggles() -> Array:
	return [["god", "Vida infinita"], ["nocd", "Sem recarga"], ["ult", "Ult sempre cheia"], ["freeze", "Bots parados"]]


static func buttons() -> Array:
	return [["reset_cd", "Resetar recargas"], ["heal", "Curar todos"], ["dummy", "Gerar boneco"], ["clear_dummy", "Tirar bonecos"],
		["kill", "Derrotar inimigos"], ["reload", "Recarregar JSON"]]


# lista de widgets: [Rect2, tipo, id]
static func layout(g) -> Array:
	var out: Array = []
	var x := PANEL.position.x + 12.0
	var y := PANEL.position.y + 40.0
	var tg := toggles()
	for i in range(tg.size()):
		out.append([Rect2(x + (i % 2) * 152.0, y + int(i / 2) * 26.0, 146.0, 22.0), "toggle", tg[i][0]])
	y += 56.0
	for i in range(3):
		out.append([Rect2(x + 70.0 + i * 76.0, y, 70.0, 20.0), "speed", [0.5, 1.0, 2.0][i]])
	y += 28.0
	var bt := buttons()
	for i in range(bt.size()):
		out.append([Rect2(x + (i % 2) * 152.0, y + int(i / 2) * 26.0, 146.0, 22.0), "button", bt[i][0]])
	y += 104.0
	out.append([Rect2(x, y, 22.0, 22.0), "hero", -1])
	out.append([Rect2(x + 124.0, y, 22.0, 22.0), "hero", 1])
	out.append([Rect2(x + 152.0, y, 22.0, 22.0), "part", -1])
	out.append([Rect2(x + 278.0, y, 22.0, 22.0), "part", 1])
	y += 30.0
	var fields := field_list(g)
	for i in range(g.adm_scroll, mini(fields.size(), g.adm_scroll + ROWS)):
		var ry: float = y + (i - g.adm_scroll) * 22.0
		out.append([Rect2(x + 214.0, ry, 22.0, 18.0), "dec", fields[i]])
		out.append([Rect2(x + 238.0, ry, 38.0, 18.0), "value", fields[i]])
		out.append([Rect2(x + 278.0, ry, 22.0, 18.0), "inc", fields[i]])
	out.append([Rect2(x, PANEL.end.y - 30.0, 146.0, 22.0), "save", 0])
	out.append([Rect2(x + 152.0, PANEL.end.y - 30.0, 146.0, 22.0), "close", 0])
	return out


static func parts() -> Array:
	return ["heroi", "b", "q", "e", "r", "s", "geral"]


static func part_name(g, p: String) -> String:
	if p == "heroi":
		return "Herói"
	if p == "geral":
		return "Geral"
	return "%s: %s" % [p.to_upper(), g.BAL.get(g.adm_hero, {}).get("skills", {}).get(p, {}).get("nome", p)]


# dicionário que está sendo editado agora
static func target(g) -> Dictionary:
	var p: String = parts()[g.adm_part]
	if p == "geral":
		return g.BAL.get("geral", {})
	var h: Dictionary = g.BAL.get(g.adm_hero, {})
	if p == "heroi":
		return h
	return h.get("skills", {}).get(p, {})


# campos numéricos: "chave" ou "tiro/chave" (tiro = projétil da skill)
static func field_list(g) -> Array:
	var d := target(g)
	var out: Array = []
	# CARGAS sempre em primeiro nas skills Q, E, Shift e R (mesmo se o balance.json ainda não tiver a chave)
	var p: String = parts()[g.adm_part]
	if p in ["q", "e", "s", "r"]:
		out.append("cargas")
	for k in d:
		if str(k).begins_with("_") or str(k) == "cargas":
			continue
		if d[k] is float or d[k] is int:
			out.append(str(k))
		elif k == "tiro" and d[k] is Dictionary:
			for k2 in d[k]:
				if d[k][k2] is float or d[k][k2] is int:
					out.append("tiro/" + str(k2))
	return out


static func get_field(g, f: String) -> float:
	var d := target(g)
	if f.begins_with("tiro/"):
		return float(d.get("tiro", {}).get(f.substr(5), 0.0))
	return float(d.get(f, 1.0 if f == "cargas" else 0.0))


static func set_field(g, f: String, v: float) -> void:
	var d := target(g)
	if f.begins_with("tiro/"):
		d["tiro"][f.substr(5)] = v
	else:
		d[f] = v


# campos que o jogo lê como número inteiro: andar de 0,1 em 0,1 não mudava nada (1,7 ainda vale 1)
const INT_FIELDS := ["cargas", "perfura", "quica", "salta", "quantidade", "rounds_para_vencer_1x1", "rounds_para_vencer_3x3", "rodadas"]


static func is_int_field(f: String) -> bool:
	return f.get_file() in INT_FIELDS or f.trim_prefix("tiro/") in INT_FIELDS


static func step_of(v: float) -> float:
	var a := absf(v)
	if a >= 100.0:
		return 10.0
	if a >= 20.0:
		return 2.0
	if a >= 5.0:
		return 1.0
	if a >= 1.0:
		return 0.1
	return 0.05


static func click(g, mp: Vector2) -> bool:
	if not PANEL.has_point(mp):
		return false
	for w in layout(g):
		var r: Rect2 = w[0]
		if not r.has_point(mp):
			continue
		g.sfx.play("click", -6.0)
		match w[1]:
			"toggle":
				g.adm[w[2]] = not g.adm.get(w[2], false)
				g.adm_used = true
			"speed":
				g.adm["speed"] = w[2]
				g.adm_used = true
			"button":
				g.adm_action(w[2])
			"hero":
				var i: int = (g.ORDER.find(g.adm_hero) + int(w[2]) + g.ORDER.size()) % g.ORDER.size()
				g.adm_hero = g.ORDER[i]
				g.adm_scroll = 0
			"part":
				g.adm_part = (g.adm_part + int(w[2]) + parts().size()) % parts().size()
				g.adm_scroll = 0
			"dec", "inc":
				var v := get_field(g, w[2])
				var whole := is_int_field(str(w[2]))
				var st := 1.0 if whole else step_of(v)
				var nv := (roundf(v) if whole else v) + (st if w[1] == "inc" else -st)
				if str(w[2]) == "cargas":
					nv = clampf(nv, 1.0, 9.0)
				if str(w[2]) != "aceleracao":
					nv = maxf(0.0, nv)
				set_field(g, w[2], snappedf(nv, 0.01))
				g.apply_balance()
				g.adm_used = true
			"value":
				g.adm_begin_edit(w[2], r)
			"save":
				g.adm_save_balance()
			"close":
				g.adm_open = false
				g.adm_cancel_edit()
		return true
	return true


static func wheel(g, dir: int) -> void:
	g.adm_scroll = clampi(g.adm_scroll + dir, 0, maxi(0, field_list(g).size() - ROWS))


static func button_look(g, r: Rect2, label: String, on: bool, mp: Vector2) -> void:
	var hov := r.has_point(mp)
	UI.hov(g, r, hov)   # som de hover
	g.draw_rect(r, Color(0.25, 0.32, 0.75) if on else (Color(0.16, 0.18, 0.28) if hov else Color(0.09, 0.1, 0.16)))
	g.draw_rect(r, Color.WHITE if on else Color(0.35, 0.4, 0.6), false, 1.0)
	UI.text(g, label, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 4.0), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


static func draw(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	g.draw_rect(PANEL, Color(0.03, 0.035, 0.06, 0.94))
	g.draw_rect(PANEL, GOLD, false, 2.0)
	UI.text(g, "PAINEL ADM", Vector2(PANEL.position.x + 12, PANEL.position.y + 24), 16, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "clique no número para digitar  ·  F1 fecha", Vector2(PANEL.position.x, PANEL.position.y + 24), 9, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, PANEL.size.x - 12.0)
	var tg := {}
	for t in toggles():
		tg[t[0]] = t[1]
	var bt := {}
	for b in buttons():
		bt[b[0]] = b[1]
	var x := PANEL.position.x + 12.0
	UI.text(g, "Velocidade", Vector2(x, PANEL.position.y + 110), 10, Color(0.8, 0.82, 0.92))
	var fields := field_list(g)
	for w in layout(g):
		var r: Rect2 = w[0]
		match w[1]:
			"toggle":
				button_look(g, r, ("[x] " if g.adm.get(w[2], false) else "[ ] ") + tg[w[2]], g.adm.get(w[2], false), mp)
			"speed":
				button_look(g, r, "%sx" % str(w[2]), is_equal_approx(float(g.adm.get("speed", 1.0)), float(w[2])), mp)
			"button":
				button_look(g, r, bt[w[2]], false, mp)
			"hero", "part":
				button_look(g, r, "<" if int(w[2]) < 0 else ">", false, mp)
			"dec":
				button_look(g, r, "-", false, mp)
			"inc":
				button_look(g, r, "+", false, mp)
			"value":
				if r.has_point(mp) or g.adm_edit == w[2]:
					g.draw_rect(r, Color(0.25, 0.32, 0.75, 0.5))
				g.draw_rect(r, Color(0.35, 0.4, 0.6, 0.6), false, 1.0)
			"save":
				button_look(g, r, "Salvar no balance.json", false, mp)
			"close":
				button_look(g, r, "Fechar", false, mp)
	# editor de balanceamento
	var y := PANEL.position.y + 228.0
	UI.text(g, "BALANCEAMENTO AO VIVO", Vector2(x, y - 10.0), 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, str(g.BAL.get(g.adm_hero, {}).get("heroi", g.adm_hero)), Vector2(x + 24.0, y + 15.0), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 98.0)
	UI.text(g, part_name(g, parts()[g.adm_part]), Vector2(x + 176.0, y + 15.0), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 100.0)
	y += 30.0
	for i in range(g.adm_scroll, mini(fields.size(), g.adm_scroll + ROWS)):
		var ry: float = y + (i - g.adm_scroll) * 22.0
		if (i % 2) == 0:
			g.draw_rect(Rect2(x - 4.0, ry - 2.0, 306.0, 22.0), Color(1, 1, 1, 0.04))
		if fields[i] == "cargas":
			g.draw_rect(Rect2(x - 4.0, ry - 2.0, 306.0, 22.0), Color(0.94, 0.7, 0.29, 0.14))
			UI.text(g, "CARGAS (usos guardados)", Vector2(x, ry + 13.0), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 205.0, true)
		else:
			UI.text(g, fields[i].replace("tiro/", "tiro · "), Vector2(x, ry + 13.0), 10, Color(0.85, 0.87, 0.95), HORIZONTAL_ALIGNMENT_LEFT, 205.0)
		var v := get_field(g, fields[i])
		UI.text(g, ("%d" % int(v)) if is_equal_approx(v, roundf(v)) else ("%.2f" % v), Vector2(x + 236.0, ry + 13.0), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 42.0, true)
	if fields.size() > ROWS:
		UI.text(g, "role o mouse (%d/%d)" % [mini(fields.size(), g.adm_scroll + ROWS), fields.size()], Vector2(x, y + ROWS * 22.0 + 10.0), 9, Color(0.6, 0.62, 0.72))
	if g.adm_msg_t > 0.0:
		UI.text(g, g.adm_msg, Vector2(x, PANEL.end.y - 40.0), 10, Color(0.6, 1.0, 0.7), HORIZONTAL_ALIGNMENT_LEFT, 300.0)
