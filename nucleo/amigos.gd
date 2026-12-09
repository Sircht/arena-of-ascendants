extends RefCounted
# AMIGOS e GRUPO.
# Hoje tudo é local: as contas deste computador (accounts.gd -> get_social/set_social) e os
# visitantes da cidade (bots, sempre online). Para um jogo online, troque só a seção BACKEND por
# chamadas ao servidor: a interface (ui_city.gd) usa apenas as funções públicas daqui.

const MAX_PARTY := 2   # você + 2 = time do 3x3


# ---------------------------------------------------------------- BACKEND (local)
static func _load(g) -> Dictionary:
	if g.accounts == null or g.acc_name == "":
		return {"friends": {}, "in": [], "out": []}
	return g.accounts.get_social(g.acc_name)


static func _save(g, d: Dictionary) -> void:
	if g.accounts != null and g.acc_name != "":
		g.accounts.set_social(g.acc_name, d)


static func _account_exists(g, n: String) -> bool:
	return g.accounts != null and g.accounts.exists(n)


static func _real_name(g, n: String) -> String:
	return g.accounts.display_name(n) if _account_exists(g, n) else n


# o outro lado do pedido (só contas locais; bots aceitam na hora)
static func _push_other(g, other: String, field: String, add: bool, who: String) -> void:
	var d: Dictionary = g.accounts.get_social(other)
	var arr: Array = d.get(field, [])
	arr = arr.filter(func(x): return str(x).to_lower() != who.to_lower())
	if add:
		arr.append(who)
	d[field] = arr
	g.accounts.set_social(other, d)


static func _friend_other(g, other: String, who: String, add: bool) -> void:
	var d: Dictionary = g.accounts.get_social(other)
	var fr: Dictionary = d.get("friends", {})
	for k in fr.keys():
		if str(k).to_lower() == who.to_lower():
			fr.erase(k)
	if add:
		fr[who] = {"since": int(Time.get_unix_time_from_system()), "bot": false}
	d["friends"] = fr
	for f in ["in", "out"]:
		d[f] = (d.get(f, []) as Array).filter(func(x): return str(x).to_lower() != who.to_lower())
	g.accounts.set_social(other, d)


# ---------------------------------------------------------------- API
static func friends(g) -> Dictionary:
	return _load(g).get("friends", {})


static func incoming(g) -> Array:
	return _load(g).get("in", [])


static func outgoing(g) -> Array:
	return _load(g).get("out", [])


static func is_friend(g, n: String) -> bool:
	for k in friends(g):
		if str(k).to_lower() == n.to_lower():
			return true
	return false


static func find_bot(g, n: String) -> Variant:
	for b in g.city.get("bots", []):
		if str(b["n"]).to_lower() == n.strip_edges().to_lower():
			return b
	return null


# Envia pedido. Devolve a mensagem para mostrar na tela.
static func send_request(g, n: String) -> String:
	n = n.strip_edges()
	if n == "":
		return "Digite o nome de alguém."
	if n.to_lower() == str(g.acc_name).to_lower():
		return "Esse é você!"
	if is_friend(g, n):
		return "Vocês já são amigos."
	var d := _load(g)
	var b = find_bot(g, n)
	if b != null:
		d["friends"][b["n"]] = {"since": int(Time.get_unix_time_from_system()), "bot": true, "cls": b["cls"]}
		_save(g, d)
		return "%s aceitou seu pedido de amizade!" % b["n"]
	if not _account_exists(g, n):
		return "Ninguém chamado \"%s\" (contas deste PC e visitantes da cidade)." % n
	var rn := _real_name(g, n)
	# ele já tinha te convidado: vira amizade direto
	for x in d.get("in", []):
		if str(x).to_lower() == n.to_lower():
			accept(g, str(x))
			return "Agora você e %s são amigos!" % rn
	for x in d.get("out", []):
		if str(x).to_lower() == n.to_lower():
			return "Pedido para %s já enviado. Vira amizade quando aceitarem." % rn
	d["out"].append(rn)
	_save(g, d)
	_push_other(g, rn, "in", true, g.acc_name)
	return "Pedido enviado para %s." % rn


static func accept(g, n: String) -> void:
	var d := _load(g)
	d["in"] = (d["in"] as Array).filter(func(x): return str(x).to_lower() != n.to_lower())
	d["friends"][n] = {"since": int(Time.get_unix_time_from_system()), "bot": false}
	_save(g, d)
	if _account_exists(g, n):
		_friend_other(g, n, g.acc_name, true)


static func decline(g, n: String) -> void:
	var d := _load(g)
	d["in"] = (d["in"] as Array).filter(func(x): return str(x).to_lower() != n.to_lower())
	_save(g, d)
	if _account_exists(g, n):
		_push_other(g, n, "out", false, g.acc_name)


static func cancel(g, n: String) -> void:
	var d := _load(g)
	d["out"] = (d["out"] as Array).filter(func(x): return str(x).to_lower() != n.to_lower())
	_save(g, d)
	if _account_exists(g, n):
		_push_other(g, n, "in", false, g.acc_name)


static func remove(g, n: String) -> void:
	var d := _load(g)
	for k in d["friends"].keys():
		if str(k).to_lower() == n.to_lower():
			d["friends"].erase(k)
	_save(g, d)
	leave_party(g, n)
	if _account_exists(g, n):
		_friend_other(g, n, g.acc_name, false)


# [online, texto do status]
static func status(g, n: String) -> Array:
	var b = find_bot(g, n)
	if b != null:
		match str(b.get("st", "praca")):
			"partida":
				return [true, "Em partida"]
			"fila":
				return [true, "Na fila"]
			"grupo":
				return [true, "No seu grupo"]
		return [true, "Na praça de Pedraluz"]
	if _account_exists(g, n):
		var ls: int = g.accounts.last_seen(n)
		if ls <= 0:
			return [false, "Offline"]
		var mins := int((Time.get_unix_time_from_system() - ls) / 60.0)
		if mins < 60:
			return [false, "Visto há %d min" % maxi(1, mins)]
		if mins < 60 * 24:
			return [false, "Visto há %d h" % int(mins / 60.0)]
		return [false, "Visto há %d dias" % int(mins / 1440.0)]
	return [false, "Offline"]


# perfil público: {n, cls, lv, games, wins, kills, title, bot}
static func profile_of(g, n: String) -> Dictionary:
	var b = find_bot(g, n)
	if b != null:
		var r := RandomNumberGenerator.new()
		r.seed = hash(str(b["n"]))
		var games := r.randi_range(40, 900)
		return {"n": b["n"], "cls": b["cls"], "lv": r.randi_range(4, 46), "games": games, "wins": int(games * r.randf_range(0.38, 0.66)),
			"kills": int(games * r.randf_range(2.0, 6.5)), "title": b.get("title", ""), "bot": true}
	if _account_exists(g, n):
		var p: Dictionary = g.accounts.get_profile(n)
		var best := ""
		var bg := -1
		for h in p.get("heroes", {}):
			if int(p["heroes"][h].get("g", 0)) > bg:
				bg = int(p["heroes"][h].get("g", 0))
				best = h
		var lv: Array = g.accounts.level_of(int(p.get("xp", 0)))
		return {"n": _real_name(g, n), "cls": best if best != "" else "war", "lv": lv[0], "games": int(p.get("games", 0)),
			"wins": int(p.get("wins", 0)), "kills": int(p.get("kills", 0)), "title": g.accounts.get_title(n), "bot": false}
	return {"n": n, "cls": "war", "lv": 1, "games": 0, "wins": 0, "kills": 0, "title": "", "bot": false}


# ---------------------------------------------------------------- grupo
static func in_party(g, n: String) -> bool:
	for p in g.party:
		if str(p["n"]).to_lower() == n.to_lower():
			return true
	return false


static func invite(g, n: String) -> String:
	if in_party(g, n):
		return "%s já está no seu grupo." % n
	if g.party.size() >= MAX_PARTY:
		return "Grupo cheio (3 com você). Tire alguém para convidar."
	var st := status(g, n)
	if not st[0]:
		return "%s está offline." % n
	var b = find_bot(g, n)
	if b == null:
		return "%s não está na cidade agora." % n
	if str(b.get("st", "")) == "partida":
		return "%s está em partida. Tente daqui a pouco." % n
	g.party.append({"n": b["n"], "cls": b["cls"]})
	b["st"] = "grupo"
	return "%s entrou no seu grupo!" % b["n"]


static func leave_party(g, n: String) -> void:
	g.party = g.party.filter(func(p): return str(p["n"]).to_lower() != n.to_lower())
	var b = find_bot(g, n)
	if b != null and str(b.get("st", "")) == "grupo":
		b["st"] = "praca"
