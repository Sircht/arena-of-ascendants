extends RefCounted
# Painel de ADM do lobby (F1 no hub ou clique no selo ADM). Só para contas de data/adm.json.
# Mexe nas contas DESTE PC: nível, maestria, títulos de tester, conquistas, histórico.

const UI := preload("res://interface/ui.gd")
const PRG := preload("res://nucleo/progress.gd")
const ACC := preload("res://nucleo/accounts.gd")
const MERC := preload("res://nucleo/mercado.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.05, 0.06, 0.1, 0.97)
const LINE := Color(0.35, 0.4, 0.6)
const PANEL := Rect2(560, 86, 384, 500)
const GOLD_Y := 488.0   # linha do OURO no painel
const GOLD_LE := Rect2(576, 520, 160, 26)


static func open(g) -> void:
	g.hadm_open = true
	if g.hadm_acc == "":
		g.hadm_acc = g.acc_name
	g.hadm_confirm = ""
	g.sfx.play("click")


# campo para digitar o ouro exato da conta escolhida (ENTER aplica)
static func gold_le(g) -> LineEdit:
	if g.city.has("adm_le") and is_instance_valid(g.city["adm_le"]):
		return g.city["adm_le"]
	var le := LineEdit.new()
	g.style_le(le, 13, true)
	le.max_length = 9
	le.placeholder_text = "prata exata + ENTER"
	le.position = GOLD_LE.position
	le.size = GOLD_LE.size
	le.visible = false
	le.text_submitted.connect(func(t):
		var v := str(t).strip_edges()
		if v.is_valid_int():
			set_gold(g, int(v))
		le.text = ""
		le.release_focus())
	g.ui_layer.add_child(le)
	g.city["adm_le"] = le
	return le


static func set_gold(g, v: int) -> void:
	var n: String = g.hadm_acc
	var p: Dictionary = g.accounts.get_profile(n)
	p["gold"] = clampi(v, 0, 99999999)
	g.accounts.save_profile(n, p)
	if n == g.acc_name:
		g.refresh_profile()
	msg(g, "Prata de %s: %d" % [n, int(p["gold"])])
	g.sfx.play("lockin", -6.0)


static func close(g) -> void:
	g.hadm_open = false
	if g.city.has("adm_le") and is_instance_valid(g.city["adm_le"]):
		g.city["adm_le"].visible = false
		g.city["adm_le"].release_focus()
	g.refresh_profile()


static func msg(g, s: String) -> void:
	g.hadm_msg = s
	g.hadm_msg_t = 2.5


# [rect, id, texto]
static func buttons(g) -> Array:
	var out: Array = []
	var x := PANEL.position.x + 16
	var w := (PANEL.size.x - 40) * 0.5
	out.append([Rect2(x, PANEL.position.y + 50, 26, 26), "acc-", "<"])
	out.append([Rect2(PANEL.end.x - 42, PANEL.position.y + 50, 26, 26), "acc+", ">"])
	var y := PANEL.position.y + 112
	for row in [[["lv+", "+1 NÍVEL"], ["lv-", "-1 NÍVEL"]], [["lv10", "+10 NÍVEIS"], ["xp0", "ZERAR NÍVEL"]]]:
		out.append([Rect2(x, y, w, 28), row[0][0], row[0][1]])
		out.append([Rect2(x + w + 8, y, w, 28), row[1][0], row[1][1]])
		y += 34
	y += 26
	out.append([Rect2(x + 60, y - 22, 22, 20), "hero-", "<"])
	out.append([Rect2(x + 190, y - 22, 22, 20), "hero+", ">"])
	out.append([Rect2(x, y, w, 28), "m+", "+1 NÍVEL MAESTRIA"])
	out.append([Rect2(x + w + 8, y, w, 28), "m0", "ZERAR MAESTRIA"])
	y += 34
	out.append([Rect2(x, y, w, 28), "m_all", "MAESTRIA MÁX. (TODOS)"])
	out.append([Rect2(x + w + 8, y, w, 28), "m_none", "ZERAR MAESTRIAS"])
	y += 46
	out.append([Rect2(x, y, w, 28), "alpha", ""])
	out.append([Rect2(x + w + 8, y, w, 28), "beta", ""])
	y += 34
	out.append([Rect2(x, y, w, 28), "ach_all", "LIBERAR CONQUISTAS"])
	out.append([Rect2(x + w + 8, y, w, 28), "ach0", "TIRAR LIBERADAS"])
	y += 34
	out.append([Rect2(x, y, w, 28), "hist0", "LIMPAR HISTÓRICO"])
	out.append([Rect2(x + w + 8, y, w, 28), "reset", "ZERAR PERFIL"])
	# ouro (moeda do mercado)
	var gw := (PANEL.size.x - 32 - 18) / 4.0
	for i in range(4):
		var gid: String = ["g-1000", "g-100", "g+100", "g+1000"][i]
		out.append([Rect2(x + i * (gw + 6), GOLD_Y, gw, 26), gid, ["-1000", "-100", "+100", "+1000"][i]])
	out.append([Rect2(x + 168, GOLD_Y + 32, 96, 26), "g0", "ZERAR PRATA"])
	out.append([Rect2(x + 270, GOLD_Y + 32, 82, 26), "mat", "+10 MATERIAIS"])
	out.append([Rect2(PANEL.end.x - 84, PANEL.position.y + 12, 68, 22), "close", "FECHAR F1"])
	return out


static func click(g, mp: Vector2) -> bool:
	if not PANEL.has_point(mp):
		close(g)
		return true
	for b in buttons(g):
		if b[0].has_point(mp):
			press(g, b[1])
			return true
	return true


static func press(g, id: String) -> void:
	var acc = g.accounts
	var n: String = g.hadm_acc
	var p: Dictionary = acc.get_profile(n)
	var lv: int = acc.level_of(int(p.get("xp", 0)))[0]
	var hero: String = g.ORDER[g.hadm_hero % g.ORDER.size()]
	var hname: String = str(g.BAL.get(hero, {}).get("heroi", hero))
	var niveis: Array = PRG.mastery_cfg().get("niveis", [0])
	var save := true
	# ações perigosas pedem um segundo clique
	if id in ["reset", "ach0", "hist0", "m_none"] and g.hadm_confirm != id:
		g.hadm_confirm = id
		msg(g, "Clique de novo para confirmar")
		g.sfx.play("block", -6.0)
		return
	g.hadm_confirm = ""
	match id:
		"close":
			close(g)
			return
		"acc-", "acc+":
			var list: Array = acc.list_accounts()
			var i: int = list.find(n)
			g.hadm_acc = list[posmod(i + (1 if id == "acc+" else -1), list.size())]
			save = false
		"hero-", "hero+":
			g.hadm_hero = posmod(g.hadm_hero + (1 if id == "hero+" else -1), g.ORDER.size())
			save = false
		"lv+":
			p["xp"] = ACC.xp_total_for(lv + 1)
			msg(g, "%s agora é nível %d" % [n, lv + 1])
		"lv10":
			p["xp"] = ACC.xp_total_for(lv + 10)
			msg(g, "%s agora é nível %d" % [n, lv + 10])
		"lv-":
			p["xp"] = ACC.xp_total_for(maxi(1, lv - 1))
			msg(g, "%s agora é nível %d" % [n, maxi(1, lv - 1)])
		"xp0":
			p["xp"] = 0
			msg(g, "Nível zerado")
		"m+", "m0":
			var hd: Dictionary = p["heroes"].get(hero, {"g": 0, "w": 0, "k": 0, "d": 0, "a": 0})
			var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
			hd["mxp"] = 0 if id == "m0" else int(niveis[mini(int(ml[0]), niveis.size() - 1)])
			p["heroes"][hero] = hd
			msg(g, "Maestria de %s: %s" % [hname, PRG.mastery_level(int(hd["mxp"]))[1]])
		"m_all", "m_none":
			for h in g.ORDER:
				var hd: Dictionary = p["heroes"].get(h, {"g": 0, "w": 0, "k": 0, "d": 0, "a": 0})
				hd["mxp"] = int(niveis[niveis.size() - 1]) if id == "m_all" else 0
				p["heroes"][h] = hd
			msg(g, "Maestrias no máximo" if id == "m_all" else "Maestrias zeradas")
		"alpha", "beta":
			var t: Array = acc.get_tester(n)
			if t.has(id):
				t.erase(id)
			else:
				t.append(id)
			acc.set_tester(n, t)
			msg(g, "%s: %s" % [PRG.TESTER_TITLES[id], "dado" if t.has(id) else "removido"])
			save = false
		"ach_all":
			# libera os títulos sem mexer em nenhuma estatística do perfil
			acc.set_unlocked(n, PRG.achievements().map(func(a): return str(a.get("id", ""))))
			msg(g, "Todas as conquistas liberadas (estatísticas intactas)")
			save = false
		"ach0":
			acc.set_unlocked(n, [])
			msg(g, "Liberações do ADM removidas (estatísticas intactas)")
			save = false
		"hist0":
			acc.clear_history(n)
			msg(g, "Histórico de %s limpo" % n)
			save = false
		"g-1000", "g-100", "g+100", "g+1000":
			var dv := int(id.substr(1))
			p["gold"] = maxi(0, int(p.get("gold", 0)) + dv)
			msg(g, "Prata de %s: %d" % [n, int(p["gold"])])
		"g0":
			p["gold"] = 0
			msg(g, "Prata de %s zerada" % n)
		"mat":
			for m in MERC.cfg().get("materiais", []):
				MERC.add_item(p, str(m["id"]), 10)
			msg(g, "+10 de cada material para %s" % n)
		"reset":
			p = acc.empty_profile()
			acc.clear_history(n)
			msg(g, "Perfil de %s zerado" % n)
	if save:
		acc.save_profile(n, p)
	g.sfx.play("click", -4.0)
	if n == g.acc_name:
		g.refresh_profile()


static func draw(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	gold_le(g).visible = true
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0, 0, 0, 0.35))
	g.draw_rect(PANEL, INK)
	g.draw_rect(PANEL, Color(0.9, 0.3, 0.3), false, 2.0)
	var x := PANEL.position.x + 16
	UI.text(g, "PAINEL ADM  ·  CONTAS", Vector2(x, PANEL.position.y + 28), 15, Color(1, 0.45, 0.4), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var n: String = g.hadm_acc
	var p: Dictionary = g.accounts.get_profile(n)
	var lvl: Array = g.accounts.level_of(int(p.get("xp", 0)))
	UI.text(g, n + ("  (você)" if n == g.acc_name else ""), Vector2(x + 30, PANEL.position.y + 69), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x - 92, true)
	UI.text(g, "Nível %d  ·  %d XP  ·  %d partidas  ·  %d no histórico" % [lvl[0], int(p.get("xp", 0)), int(p.get("games", 0)), g.accounts.get_history(n).size()],
		Vector2(x, PANEL.position.y + 98), 10, Color(0.8, 0.82, 0.92), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x - 32)
	var hero: String = g.ORDER[g.hadm_hero % g.ORDER.size()]
	var hd: Dictionary = p.get("heroes", {}).get(hero, {})
	var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
	var bs: Array = buttons(g)
	var hy: float = 0.0
	for b in bs:
		if b[1] == "hero-":
			hy = b[0].position.y
	UI.text(g, "HERÓI", Vector2(x, hy + 15), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "%s · %s" % [str(g.BAL.get(hero, {}).get("heroi", hero)), ml[1]], Vector2(x + 84, hy + 15), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 104.0, true)
	UI.text(g, "PRATA", Vector2(x, GOLD_Y - 8), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "%s de Prata" % UI.num(int(p.get("gold", 0))), Vector2(x + 40, GOLD_Y - 8), 11, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var tester: Array = g.accounts.get_tester(n)
	for b in bs:
		var r: Rect2 = b[0]
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		var label: String = b[2]
		var on := false
		if b[1] in ["alpha", "beta"]:
			on = tester.has(b[1]) or PRG.tester_phases({}, n).has(b[1])
			label = "%s: %s" % [PRG.TESTER_TITLES[b[1]].to_upper(), "SIM" if on else "NÃO"]
		var danger: bool = b[1] in ["reset", "ach0", "hist0", "m_none", "xp0", "m0", "g0", "g-1000", "g-100"]
		var bg := Color(0.25, 0.32, 0.75) if on else (Color(0.24, 0.07, 0.07) if danger else Color(0.08, 0.09, 0.15))
		if g.hadm_confirm == b[1]:
			bg = Color(0.6, 0.12, 0.1)
		if hov:
			bg = bg.lightened(0.12)
		g.draw_rect(r, bg)
		g.draw_rect(r, Color.WHITE if hov else LINE, false, 1.0)
		UI.text(g, label, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 4), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	UI.text(g, "Liberar não mexe nas estatísticas. Na aba CONQUISTAS, botão direito libera/tira uma só.", Vector2(x, PANEL.end.y - 20), 8, Color(0.6, 0.62, 0.75), HORIZONTAL_ALIGNMENT_LEFT, PANEL.size.x - 32)
	UI.text(g, "Nomes nas listas de data/testers.json ganham o título sempre.", Vector2(x, PANEL.end.y - 9), 8, Color(0.6, 0.62, 0.75), HORIZONTAL_ALIGNMENT_LEFT, PANEL.size.x - 32)
	if g.hadm_msg_t > 0.0:
		g.draw_rect(Rect2(PANEL.position.x + 2, PANEL.end.y - 30, PANEL.size.x - 4, 28), INK)
		UI.text(g, g.hadm_msg, Vector2(x, PANEL.end.y - 11), 11, Color(1, 0.9, 0.6, minf(1.0, g.hadm_msg_t * 2.0)), HORIZONTAL_ALIGNMENT_LEFT, PANEL.size.x - 110, true)
