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


